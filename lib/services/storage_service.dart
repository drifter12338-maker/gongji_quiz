import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/question.dart';
import '../models/session.dart';

/// 用户设置
class AppSettings {
  AppSettings({
    this.dailyTarget = 30,
    this.autoNext = true,
  });

  /// 每日任务题量，默认 30
  int dailyTarget;

  /// 答对后是否自动进入下一题（答错永远需要手动点“下一题”）
  bool autoNext;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'dailyTarget': dailyTarget,
        'autoNext': autoNext,
      };

  factory AppSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AppSettings();
    return AppSettings(
      dailyTarget: ((json['dailyTarget'] as num?)?.toInt() ?? 30).clamp(5, 100).toInt(),
      autoNext: json['autoNext'] != false,
    );
  }
}

/// 错题本条目
class WrongRecord {
  WrongRecord({
    required this.questionId,
    required this.chapter,
    required this.wrongCount,
    required this.lastWrongAt,
  });

  final String questionId;
  final String chapter;
  int wrongCount;
  DateTime lastWrongAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'chapter': chapter,
        'wrongCount': wrongCount,
        'lastWrongAt': lastWrongAt.toIso8601String(),
      };

  factory WrongRecord.fromJson(Map<String, dynamic> json) => WrongRecord(
        questionId: json['questionId']?.toString() ?? '',
        chapter: json['chapter']?.toString() ?? '未分类',
        wrongCount: (json['wrongCount'] as num?)?.toInt() ?? 1,
        lastWrongAt: DateTime.tryParse(json['lastWrongAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// 全局学习统计
class AppStats {
  AppStats({
    this.totalAnswered = 0,
    this.totalCorrect = 0,
    Map<String, int>? dailyAnswered,
    Map<String, int>? dailyCorrect,
    Map<String, int>? chapterAnswered,
    Map<String, int>? chapterCorrect,
    Map<String, int>? freqAnswered,
    Map<String, int>? freqCorrect,
    Set<String>? masteredIds,
    Set<String>? studyDates,
    Set<String>? studiedIds,
  })  : dailyAnswered = dailyAnswered ?? <String, int>{},
        dailyCorrect = dailyCorrect ?? <String, int>{},
        chapterAnswered = chapterAnswered ?? <String, int>{},
        chapterCorrect = chapterCorrect ?? <String, int>{},
        freqAnswered = freqAnswered ?? <String, int>{},
        freqCorrect = freqCorrect ?? <String, int>{},
        masteredIds = masteredIds ?? <String>{},
        studyDates = studyDates ?? <String>{},
        studiedIds = studiedIds ?? <String>{};

  int totalAnswered;
  int totalCorrect;

  /// 日期 -> 答题数 / 答对数
  final Map<String, int> dailyAnswered;
  final Map<String, int> dailyCorrect;

  /// 章节 -> 答题数 / 答对数
  final Map<String, int> chapterAnswered;
  final Map<String, int> chapterCorrect;

  /// 频率 high/medium/low -> 答题数 / 答对数
  final Map<String, int> freqAnswered;
  final Map<String, int> freqCorrect;

  /// 全局已掌握题目 id（连续两轮答对后加入，答错移出）
  final Set<String> masteredIds;

  /// 背题模式中标记为“已背”的题目 id
  final Set<String> studiedIds;

  /// 有答题记录的日期（yyyy-MM-dd）
  final Set<String> studyDates;

  double get accuracy =>
      totalAnswered == 0 ? 0.0 : totalCorrect / totalAnswered;

  int get todayAnswered =>
      dailyAnswered[DailyTask.dateKey(DateTime.now())] ?? 0;
  int get todayCorrect =>
      dailyCorrect[DailyTask.dateKey(DateTime.now())] ?? 0;

  /// 连续学习天数：从今天（今天没学则从昨天）向前数连续有记录的日期
  int get streakDays {
    var day = DateTime.now();
    if (!studyDates.contains(DailyTask.dateKey(day))) {
      day = day.subtract(const Duration(days: 1));
    }
    int count = 0;
    while (studyDates.contains(DailyTask.dateKey(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
      if (count > 3650) break;
    }
    return count;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'totalAnswered': totalAnswered,
        'totalCorrect': totalCorrect,
        'dailyAnswered': dailyAnswered,
        'dailyCorrect': dailyCorrect,
        'chapterAnswered': chapterAnswered,
        'chapterCorrect': chapterCorrect,
        'freqAnswered': freqAnswered,
        'freqCorrect': freqCorrect,
        'masteredIds': masteredIds.toList(),
        'studyDates': studyDates.toList(),
        'studiedIds': studiedIds.toList(),
      };

  factory AppStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AppStats();
    return AppStats(
      totalAnswered: (json['totalAnswered'] as num?)?.toInt() ?? 0,
      totalCorrect: (json['totalCorrect'] as num?)?.toInt() ?? 0,
      dailyAnswered: _intMap(json['dailyAnswered']),
      dailyCorrect: _intMap(json['dailyCorrect']),
      chapterAnswered: _intMap(json['chapterAnswered']),
      chapterCorrect: _intMap(json['chapterCorrect']),
      freqAnswered: _intMap(json['freqAnswered']),
      freqCorrect: _intMap(json['freqCorrect']),
      masteredIds: _stringSet(json['masteredIds']),
      studyDates: _stringSet(json['studyDates']),
      studiedIds: _stringSet(json['studiedIds']),
    );
  }

  static Map<String, int> _intMap(dynamic value) {
    final out = <String, int>{};
    if (value is Map) {
      value.forEach((k, v) {
        if (v is num) out[k.toString()] = v.toInt();
      });
    }
    return out;
  }

  static Set<String> _stringSet(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toSet();
    return <String>{};
  }
}

/// 全量持久化数据（除题库外的所有内容）
class AppData {
  AppData({
    AppSettings? settings,
    AppStats? stats,
    Map<String, WrongRecord>? wrongBook,
    this.session,
    this.dailyTask,
  })  : settings = settings ?? AppSettings(),
        stats = stats ?? AppStats(),
        wrongBook = wrongBook ?? <String, WrongRecord>{};

  AppSettings settings;
  AppStats stats;
  final Map<String, WrongRecord> wrongBook;
  QuizSession? session;
  DailyTask? dailyTask;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'settings': settings.toJson(),
        'stats': stats.toJson(),
        'wrongBook': wrongBook.map((k, v) => MapEntry(k, v.toJson())),
        'session': session?.toJson(),
        'dailyTask': dailyTask?.toJson(),
      };

  factory AppData.fromJson(
    Map<String, dynamic>? json,
    Map<String, Question> bank,
  ) {
    if (json == null) return AppData();
    final rawWrong = json['wrongBook'];
    final wrongBook = <String, WrongRecord>{};
    if (rawWrong is Map) {
      rawWrong.forEach((k, v) {
        if (v is Map) {
          final record = WrongRecord.fromJson(Map<String, dynamic>.from(v));
          if (bank.containsKey(record.questionId)) wrongBook[record.questionId] = record;
        }
      });
    }
    QuizSession? session;
    final rawSession = json['session'];
    if (rawSession is Map) {
      session = QuizSession.fromJson(
        Map<String, dynamic>.from(rawSession),
        bank,
      );
    }
    DailyTask? dailyTask;
    final rawDaily = json['dailyTask'];
    if (rawDaily is Map) {
      dailyTask = DailyTask.fromJson(Map<String, dynamic>.from(rawDaily));
    }
    return AppData(
      settings: AppSettings.fromJson(
        json['settings'] is Map
            ? Map<String, dynamic>.from(json['settings'] as Map)
            : null,
      ),
      stats: AppStats.fromJson(
        json['stats'] is Map
            ? Map<String, dynamic>.from(json['stats'] as Map)
            : null,
      ),
      wrongBook: wrongBook,
      session: session,
      dailyTask: dailyTask,
    );
  }
}

/// 本地存储：使用 shared_preferences 保存 JSON。
class StorageService {
  StorageService._(this._prefs, this.bank, this.data);

  static const String storageKey = 'gongji_quiz_data_v1';

  final SharedPreferences _prefs;
  final Map<String, Question> bank;
  AppData data;

  static StorageService? _instance;
  static StorageService get instance {
    final value = _instance;
    if (value == null) {
      throw StateError('StorageService 尚未初始化');
    }
    return value;
  }

  static Future<StorageService> init(Map<String, Question> bank) async {
    final prefs = await SharedPreferences.getInstance();
    AppData data;
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      data = AppData();
    } else {
      try {
        data = AppData.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
          bank,
        );
      } catch (_) {
        // 本地数据损坏时回退到空数据，避免 App 无法启动
        data = AppData();
      }
    }
    final service = StorageService._(prefs, bank, data);
    _instance = service;
    return service;
  }

  Future<void> save() async {
    await _prefs.setString(storageKey, jsonEncode(data.toJson()));
  }

  /// 记录一次作答（统计 + 错题本 + 学习日期）
  Future<void> recordAnswer(Question question, bool correct) async {
    final today = DailyTask.dateKey(DateTime.now());
    final stats = data.stats;
    stats.totalAnswered += 1;
    if (correct) stats.totalCorrect += 1;
    stats.studyDates.add(today);
    _bump(stats.dailyAnswered, today, 1);
    if (correct) _bump(stats.dailyCorrect, today, 1);
    _bump(stats.chapterAnswered, question.chapter, 1);
    if (correct) _bump(stats.chapterCorrect, question.chapter, 1);
    final freq = question.frequency.code;
    _bump(stats.freqAnswered, freq, 1);
    if (correct) _bump(stats.freqCorrect, freq, 1);

    if (!correct) {
      final existing = data.wrongBook[question.id];
      if (existing == null) {
        data.wrongBook[question.id] = WrongRecord(
          questionId: question.id,
          chapter: question.chapter,
          wrongCount: 1,
          lastWrongAt: DateTime.now(),
        );
      } else {
        existing.wrongCount += 1;
        existing.lastWrongAt = DateTime.now();
      }
    }
    await save();
  }

  /// 更新全局掌握状态
  Future<void> updateMastery(String questionId, {required bool mastered}) async {
    if (mastered) {
      data.stats.masteredIds.add(questionId);
    } else {
      data.stats.masteredIds.remove(questionId);
    }
    await save();
  }

  /// 背题模式：标记/取消“已背”
  Future<void> toggleStudied(String questionId, bool studied) async {
    if (studied) {
      data.stats.studiedIds.add(questionId);
    } else {
      data.stats.studiedIds.remove(questionId);
    }
    await save();
  }

  Future<void> saveSession(QuizSession? session) async {
    data.session = session;
    await save();
  }

  Future<void> saveDailyTask(DailyTask? task) async {
    data.dailyTask = task;
    await save();
  }

  Future<void> saveSettings() => save();

  /// 清空学习进度（保留设置）
  Future<void> clearProgress() async {
    data = AppData(
      settings: data.settings,
      stats: AppStats(),
      wrongBook: <String, WrongRecord>{},
      session: null,
      dailyTask: null,
    );
    await save();
  }

  /// 只重置错题本
  Future<void> resetWrongBook() async {
    data.wrongBook.clear();
    await save();
  }

  /// 删除今日任务（用于重新生成）
  Future<void> clearDailyTask() async {
    data.dailyTask = null;
    await save();
  }

  static void _bump(Map<String, int> map, String key, int delta) {
    map[key] = (map[key] ?? 0) + delta;
  }
}
