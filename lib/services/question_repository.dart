import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../models/question.dart';

/// 章节展示顺序（与 PDF 目录一致）
const List<String> kChapterOrder = <String>[
  '法理学',
  '宪法',
  '刑法',
  '行政法与行政诉讼法',
  '民法',
  '劳动和社会保障法',
  '地理常识',
  '历史常识',
  '科技常识',
  '文学常识',
  '航天科技成就',
  '经济学',
  '管理学',
  '马克思主义原理',
  '毛思想概论',
  '中国特色社会主义',
  '中共党史',
  '政治名词解释',
  '公民道德',
  '公文写作',
];

/// 题库加载与章节/抽题辅助
class QuestionRepository {
  QuestionRepository._(this.questions, this.byId, this.chapters);

  final List<Question> questions;
  final Map<String, Question> byId;

  /// 有序章节 -> 该章节题目
  final Map<String, List<Question>> chapters;

  static const String assetPath = 'assets/questions.json';
  static QuestionRepository? _cache;

  static Future<QuestionRepository> load({bool forceReload = false}) async {
    if (_cache != null && !forceReload) return _cache!;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    List<dynamic> list;
    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map && decoded['questions'] is List) {
      list = decoded['questions'] as List<dynamic>;
    } else {
      throw const FormatException('questions.json 结构错误：应为数组或包含 questions 数组');
    }

    final questions = <Question>[];
    final byId = <String, Question>{};
    for (var i = 0; i < list.length; i++) {
      final item = list[i];
      if (item is! Map) continue;
      final question = Question.fromJson(
        Map<String, dynamic>.from(item),
        fallbackId: 'q_${i + 1}',
      );
      if (question.id.isEmpty || question.stem.isEmpty) continue;
      if (byId.containsKey(question.id)) {
        throw FormatException('题库存在重复 id：${question.id}');
      }
      byId[question.id] = question;
      questions.add(question);
    }

    final chapters = <String, List<Question>>{};
    for (final chapter in kChapterOrder) {
      final items = questions.where((q) => q.chapter == chapter).toList();
      if (items.isNotEmpty) chapters[chapter] = items;
    }
    // 兼容题库中出现的非标准章节名（标准章节已在上面按顺序加入，不能重复添加）
    for (final q in questions) {
      if (kChapterOrder.contains(q.chapter)) continue;
      chapters.putIfAbsent(q.chapter, () => <Question>[]).add(q);
    }

    final repo = QuestionRepository._(questions, byId, chapters);
    _cache = repo;
    return repo;
  }

  List<Question> byChapter(String chapter) => chapters[chapter] ?? const [];

  /// 按权重无放回抽题（用于生成每日任务）。
  ///
  /// [candidates] 为候选题目，[count] 为最多抽取数量。
  List<Question> weightedSample(
    List<Question> candidates,
    int count,
    Random random,
  ) {
    final pool = List<Question>.from(candidates);
    final picked = <Question>[];
    final target = min(count, pool.length);
    while (picked.length < target && pool.isNotEmpty) {
      var total = 0.0;
      for (final q in pool) {
        total += q.baseWeight;
      }
      if (total <= 0) {
        picked.add(pool.removeAt(random.nextInt(pool.length)));
        continue;
      }
      var r = random.nextDouble() * total;
      var index = pool.length - 1;
      for (var i = 0; i < pool.length; i++) {
        r -= pool[i].baseWeight;
        if (r <= 0) {
          index = i;
          break;
        }
      }
      picked.add(pool.removeAt(index));
    }
    return picked;
  }

  /// 全部未掌握题（按全局掌握集合过滤）
  List<Question> unmastered(Set<String> masteredIds) =>
      questions.where((q) => !masteredIds.contains(q.id)).toList();
}
