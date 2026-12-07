import 'dart:math';

import 'question.dart';

/// 本次刷题任务的模式
enum QuizMode {
  daily,
  chapter,
  all,
  wrong;

  static QuizMode parse(String? raw) {
    switch ((raw ?? '').trim()) {
      case 'chapter':
        return QuizMode.chapter;
      case 'all':
        return QuizMode.all;
      case 'wrong':
        return QuizMode.wrong;
      default:
        return QuizMode.daily;
    }
  }

  String get code => name;
}

/// 本次任务中，单道题的状态。
class QuestionState {
  QuestionState({
    required this.streak,
    required this.wrongCount,
    required this.dynamicWeight,
    required this.mastered,
    this.attempts = 0,
    this.correctCount = 0,
    this.lastCorrect,
  });

  factory QuestionState.initial(Question question) => QuestionState(
        streak: 0,
        wrongCount: 0,
        dynamicWeight: question.baseWeight.toDouble(),
        mastered: false,
      );

  /// 连续答对轮数（本次任务内）
  int streak;

  /// 本次任务答错次数
  int wrongCount;

  /// 动态权重：初始为基础权重，答错 +2
  double dynamicWeight;

  /// 连续两轮答对后为 true，本次任务不再出现
  bool mastered;

  /// 本次任务累计作答次数
  int attempts;

  /// 本次任务累计答对次数
  int correctCount;

  /// 最近一次是否答对；null 表示尚未作答
  bool? lastCorrect;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'streak': streak,
        'wrongCount': wrongCount,
        'dynamicWeight': dynamicWeight,
        'mastered': mastered,
        'attempts': attempts,
        'correctCount': correctCount,
        'lastCorrect': lastCorrect,
      };

  factory QuestionState.fromJson(Map<String, dynamic> json, int fallbackWeight) {
    return QuestionState(
      streak: _toInt(json['streak']),
      wrongCount: _toInt(json['wrongCount']),
      dynamicWeight: (json['dynamicWeight'] as num?)?.toDouble() ??
          fallbackWeight.toDouble(),
      mastered: json['mastered'] == true,
      attempts: _toInt(json['attempts']),
      correctCount: _toInt(json['correctCount']),
      lastCorrect: json['lastCorrect'] is bool ? json['lastCorrect'] as bool : null,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

/// 一次“本次任务会话”。
///
/// 核心状态：
/// - [pool]：普通待出题池（新题、答错后回炉的题）
/// - [reviewPool]：第二轮复习池（streak == 1），优先级高于普通池
/// - [currentId]：当前正在作答的题
/// - [states]：每道题在本会话内的 streak / wrongCount / dynamicWeight / mastered
class QuizSession {
  QuizSession({
    required this.id,
    required this.mode,
    required this.chapter,
    required this.pool,
    required this.reviewPool,
    required this.states,
    required this.totalQuestions,
    required this.startedAt,
    this.currentId,
    this.answeredCount = 0,
    this.correctCount = 0,
    this.completed = false,
    this.pendingSelection,
    this.pendingCorrect,
    this.elapsedSeconds = 0,
    this.lastActionAt,
  });

  final String id;
  final QuizMode mode;
  final String? chapter;

  /// 普通待出题池
  final List<String> pool;

  /// streak = 1 的题，优先出题
  final List<String> reviewPool;

  /// 本次任务涉及的题目的状态
  final Map<String, QuestionState> states;

  /// 本次任务的题目总数（去重）
  final int totalQuestions;

  final DateTime startedAt;
  String? currentId;
  int answeredCount;
  int correctCount;
  bool completed;

  /// 已提交但尚未点击“下一题”的选项；用于退出重进后恢复反馈界面
  String? pendingSelection;

  /// 与 [pendingSelection] 配套的对错结果
  bool? pendingCorrect;

  /// 本次任务累计活跃作答用时（秒）
  int elapsedSeconds;

  /// 上一次作答时间，用于计算用时
  DateTime? lastActionAt;

  bool get hasPendingAnswer => pendingSelection != null;

  int get masteredCount => states.values.where((s) => s.mastered).length;

  int get wrongQuestionCount =>
      states.values.where((s) => s.wrongCount > 0).length;

  double get accuracy =>
      answeredCount == 0 ? 0.0 : correctCount / answeredCount;

  /// 会话整体进度：已掌握的题 / 总题数
  double get masteryProgress =>
      totalQuestions == 0 ? 0.0 : masteredCount / totalQuestions;

  bool get isFinished => completed;

  Iterable<String> get masteredIds =>
      states.entries.where((e) => e.value.mastered).map((e) => e.key);

  /// 抽题时使用的动态权重；状态缺失时回落到 1，避免除零。
  double weightOf(String questionId, Map<String, Question> bank) {
    final state = states[questionId];
    if (state != null) return state.dynamicWeight;
    return bank[questionId]?.baseWeight.toDouble() ?? 1.0;
  }

  /// 结束会话并累计用时。
  void finish(DateTime now) {
    completed = true;
    _accumulateElapsed(now);
    currentId = null;
    pendingSelection = null;
    pendingCorrect = null;
  }

  /// 记录一次作答的活跃用时（单次间隔最多计 5 分钟，避免挂机虚增）。
  void _accumulateElapsed(DateTime now) {
    final last = lastActionAt;
    if (last != null) {
      final delta = now.difference(last).inSeconds;
      if (delta > 0) elapsedSeconds += min(delta, 300);
    }
    lastActionAt = now;
  }

  void touchElapsed(DateTime now) => _accumulateElapsed(now);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'mode': mode.code,
        'chapter': chapter,
        'pool': pool,
        'reviewPool': reviewPool,
        'states': states.map((k, v) => MapEntry(k, v.toJson())),
        'currentId': currentId,
        'totalQuestions': totalQuestions,
        'startedAt': startedAt.toIso8601String(),
        'answeredCount': answeredCount,
        'correctCount': correctCount,
        'completed': completed,
        'pendingSelection': pendingSelection,
        'pendingCorrect': pendingCorrect,
        'elapsedSeconds': elapsedSeconds,
        'lastActionAt': lastActionAt?.toIso8601String(),
      };

  factory QuizSession.fromJson(
    Map<String, dynamic> json,
    Map<String, Question> bank,
  ) {
    final rawStates = json['states'];
    final states = <String, QuestionState>{};
    if (rawStates is Map) {
      rawStates.forEach((key, value) {
        if (value is Map) {
          final q = bank[key];
          states[key.toString()] = QuestionState.fromJson(
            Map<String, dynamic>.from(value),
            q?.baseWeight ?? 1,
          );
        }
      });
    }
    final pool = _stringList(json['pool']).where(bank.containsKey).toList();
    final review = _stringList(json['reviewPool'])
        .where((id) => bank.containsKey(id) && states.containsKey(id))
        .toList();
    // 清理状态中已结束的题，避免池里出现已掌握的题
    pool.removeWhere((id) => states[id]?.mastered == true);
    review.removeWhere((id) => states[id]?.mastered == true);

    var currentId = json['currentId']?.toString();
    if (currentId != null && !bank.containsKey(currentId)) {
      currentId = null;
    }
    final resolvedCurrentId = currentId;
    if (resolvedCurrentId != null) {
      states.putIfAbsent(
        resolvedCurrentId,
        () => QuestionState.initial(bank[resolvedCurrentId]!),
      );
      if (states[resolvedCurrentId]?.mastered == true) currentId = null;
    }
    for (final id in pool) {
      states.putIfAbsent(id, () => QuestionState.initial(bank[id]!));
    }
    for (final id in review) {
      states.putIfAbsent(id, () => QuestionState.initial(bank[id]!));
    }

    final startedAt = DateTime.tryParse(json['startedAt']?.toString() ?? '') ??
        DateTime.now();

    return QuizSession(
      id: json['id']?.toString() ?? startedAt.millisecondsSinceEpoch.toString(),
      mode: QuizMode.parse(json['mode']?.toString()),
      chapter: json['chapter']?.toString(),
      pool: pool,
      reviewPool: review,
      states: states,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ??
          states.length,
      startedAt: startedAt,
      currentId: currentId,
      answeredCount: (json['answeredCount'] as num?)?.toInt() ?? 0,
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
      completed: json['completed'] == true,
      pendingSelection: json['pendingSelection']?.toString(),
      pendingCorrect: json['pendingCorrect'] is bool
          ? json['pendingCorrect'] as bool
          : null,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
      lastActionAt: DateTime.tryParse(json['lastActionAt']?.toString() ?? ''),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return <String>[];
  }
}

/// 今日任务安排
class DailyTask {
  DailyTask({
    required this.date,
    required this.questionIds,
    this.completed = false,
  });

  final String date;
  final List<String> questionIds;
  bool completed;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date,
        'questionIds': questionIds,
        'completed': completed,
      };

  factory DailyTask.fromJson(Map<String, dynamic> json) => DailyTask(
        date: json['date']?.toString() ?? '',
        questionIds: (json['questionIds'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        completed: json['completed'] == true,
      );

  static String dateKey(DateTime time) {
    final local = time.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '${local.year}-$m-$d';
  }
}
