import 'dart:math';

import '../models/question.dart';
import '../models/session.dart';

/// 一次提交的结果
class SubmitResult {
  const SubmitResult({
    required this.question,
    required this.selected,
    required this.correct,
    required this.state,
  });

  final Question question;
  final String selected;
  final bool correct;
  final QuestionState state;
}

/// 刷题引擎（纯逻辑，不依赖 Flutter / 存储）。
///
/// 严格按需求实现：
/// 1. 待出题池按动态权重加权抽取（高频 3 / 中频 2 / 低频 1，答错 +2）；
/// 2. streak == 1 的题进入 reviewPool，优先于普通池出题；
/// 3. 答错：streak 归零、wrongCount + 1、动态权重 + 2、回到普通池；
/// 4. 答对：streak + 1；streak >= 2 标记 mastered，本次不再出现；
/// 5. 两个池都为空 → 本次任务结束。
class QuizEngine {
  QuizEngine({
    required this.bank,
    required this.session,
    Random? random,
  }) : _random = random ?? Random();

  final Map<String, Question> bank;
  final QuizSession session;
  final Random _random;

  Question? get currentQuestion {
    final id = session.currentId;
    return id == null ? null : bank[id];
  }

  bool get isFinished => session.completed;

  bool get hasPendingAnswer => session.hasPendingAnswer;

  /// 本次任务进度：已掌握题数 / 总题数
  double get progress => session.masteryProgress;

  /// 供 UI 显示“本次第 N 次作答”
  int get attemptNumber => session.answeredCount + 1;

  /// 创建一次任务会话。
  ///
  /// [questionIds] 会被去重并过滤掉题库中不存在的 id。
  static QuizSession createSession({
    required Map<String, Question> bank,
    required List<String> questionIds,
    required QuizMode mode,
    String? chapter,
  }) {
    final ids = <String>[];
    final seen = <String>{};
    for (final id in questionIds) {
      if (bank.containsKey(id) && seen.add(id)) ids.add(id);
    }
    final states = <String, QuestionState>{
      for (final id in ids) id: QuestionState.initial(bank[id]!),
    };
    return QuizSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      mode: mode,
      chapter: chapter,
      pool: List<String>.from(ids),
      reviewPool: <String>[],
      states: states,
      totalQuestions: ids.length,
      startedAt: DateTime.now(),
      lastActionAt: DateTime.now(),
      completed: ids.isEmpty,
    );
  }

  /// 开始 / 恢复：若当前没有题目则抽第一题。
  Question? start() {
    if (session.completed) return null;
    final id = session.currentId;
    if (id != null) {
      final state = session.states[id];
      if (bank.containsKey(id) && state?.mastered != true) {
        return currentQuestion;
      }
      session.currentId = null;
      session.pendingSelection = null;
      session.pendingCorrect = null;
    }
    return _drawNext();
  }

  /// 提交答案。返回 null 表示当前不可作答（已答、已结束或选项非法）。
  SubmitResult? submit(String selected) {
    if (session.completed || session.hasPendingAnswer) return null;
    final question = currentQuestion;
    if (question == null) return null;
    if (!question.options.contains(selected)) return null;

    final state = session.states[question.id];
    if (state == null) return null;

    final correct = selected == question.answer;
    final now = DateTime.now();
    session.touchElapsed(now);

    state.attempts += 1;
    state.lastCorrect = correct;
    session.answeredCount += 1;

    if (correct) {
      session.correctCount += 1;
      state.correctCount += 1;
      state.streak += 1;
      if (state.streak >= 2) {
        state.mastered = true;
        state.streak = 2;
        session.reviewPool.remove(question.id);
        session.pool.remove(question.id);
      } else {
        // streak == 1：进入第二轮复习池，优先出题
        if (!session.reviewPool.contains(question.id)) {
          session.reviewPool.add(question.id);
        }
      }
    } else {
      state.streak = 0;
      state.wrongCount += 1;
      state.dynamicWeight += 2;
      state.mastered = false;
      session.reviewPool.remove(question.id);
      // 重新加入待出题池（当前题在抽取时已移出池，因此不会重复）
      if (!session.pool.contains(question.id)) {
        session.pool.add(question.id);
      }
    }

    session.pendingSelection = selected;
    session.pendingCorrect = correct;
    return SubmitResult(
      question: question,
      selected: selected,
      correct: correct,
      state: state,
    );
  }

  /// 点击“下一题”（或答对后自动调用），抽取下一题。
  ///
  /// 若两个池都为空，结束本次任务并返回 null。
  Question? next() {
    if (session.completed) return null;
    // 未作答时不允许跳过，避免误触丢题
    if (!session.hasPendingAnswer) {
      return currentQuestion;
    }
    session.pendingSelection = null;
    session.pendingCorrect = null;
    session.currentId = null;

    final nextQuestion = _drawNext();
    if (nextQuestion == null) {
      session.finish(DateTime.now());
    }
    return nextQuestion;
  }

  Question? _drawNext() {
    _purgeInvalid();

    String? pickedId;
    if (session.reviewPool.isNotEmpty) {
      // streak == 1 的题优先
      pickedId = _weightedPick(session.reviewPool);
      if (pickedId != null) session.reviewPool.remove(pickedId);
    }
    if (pickedId == null && session.pool.isNotEmpty) {
      pickedId = _weightedPick(session.pool);
      if (pickedId != null) session.pool.remove(pickedId);
    }

    if (pickedId == null) {
      session.finish(DateTime.now());
      return null;
    }
    session.currentId = pickedId;
    return bank[pickedId];
  }

  /// 加权随机抽取；权重为当前 dynamicWeight。
  String? _weightedPick(List<String> ids) {
    final valid = ids.where((id) {
      final q = bank[id];
      if (q == null) return false;
      return session.states[id]?.mastered != true;
    }).toList();
    if (valid.isEmpty) return null;

    var total = 0.0;
    for (final id in valid) {
      total += max(0.1, session.weightOf(id, bank));
    }
    if (total <= 0) return valid[_random.nextInt(valid.length)];

    var r = _random.nextDouble() * total;
    for (final id in valid) {
      r -= max(0.1, session.weightOf(id, bank));
      if (r <= 0) return id;
    }
    return valid.last;
  }

  void _purgeInvalid() {
    bool valid(String id) =>
        bank.containsKey(id) && session.states[id]?.mastered != true;
    session.pool.removeWhere((id) => !valid(id));
    session.reviewPool.removeWhere((id) => !valid(id));
    _dedupe(session.pool);
    _dedupe(session.reviewPool);
  }

  static void _dedupe(List<String> list) {
    final seen = <String>{};
    list.retainWhere(seen.add);
  }
}
