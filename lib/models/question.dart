import 'package:flutter/foundation.dart';

/// 题型：单选 / 判断
enum QuestionType {
  single,
  judge;

  static QuestionType parse(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'judge':
      case 'true_false':
      case 'tf':
        return QuestionType.judge;
      default:
        return QuestionType.single;
    }
  }

  String get label => this == QuestionType.judge ? '判断题' : '单选题';
  String get code => this == QuestionType.judge ? 'judge' : 'single';
}

/// 考点频率：高 / 中 / 低，对应基础权重 3 / 2 / 1
enum Frequency {
  high,
  medium,
  low;

  static Frequency parse(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'high':
      case '高频':
        return Frequency.high;
      case 'low':
      case '低频':
        return Frequency.low;
      default:
        return Frequency.medium;
    }
  }

  int get weight => switch (this) {
        Frequency.high => 3,
        Frequency.medium => 2,
        Frequency.low => 1,
      };

  String get label => switch (this) {
        Frequency.high => '高频',
        Frequency.medium => '中频',
        Frequency.low => '低频',
      };

  String get code => switch (this) {
        Frequency.high => 'high',
        Frequency.medium => 'medium',
        Frequency.low => 'low',
      };
}

/// 题库中的一道题。
///
/// JSON 字段规范见 README.md 与 docs/question_schema.md。
@immutable
class Question {
  const Question({
    required this.id,
    required this.chapter,
    required this.knowledgePoint,
    required this.type,
    required this.stem,
    required this.options,
    required this.answer,
    required this.explanation,
    required this.source,
    required this.sourcePage,
    required this.frequency,
    required this.baseWeight,
  });

  final String id;
  final String chapter;
  final String knowledgePoint;
  final QuestionType type;
  final String stem;
  final List<String> options;
  final String answer;
  final String explanation;
  final String source;
  final int sourcePage;
  final Frequency frequency;

  /// 基础权重：高频 3、中频 2、低频 1。
  /// 加载时会强制与 [frequency] 对齐，见 [Question.fromJson]。
  final int baseWeight;

  int get answerIndex => options.indexOf(answer);

  bool get isJudge => type == QuestionType.judge;

  static const List<String> judgeOptions = <String>['正确', '错误'];

  factory Question.fromJson(Map<String, dynamic> json, {String? fallbackId}) {
    final type = QuestionType.parse(json['type'] as String?);
    final frequency = Frequency.parse(json['frequency'] as String?);
    final rawOptions = (json['options'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    final options = type == QuestionType.judge
        ? List<String>.from(judgeOptions)
        : rawOptions;
    final rawAnswer = (json['answer'] ?? '').toString().trim();
    final answer = type == QuestionType.judge
        ? _normalizeJudgeAnswer(rawAnswer)
        : rawAnswer;
    final page = _asInt(json['sourcePage'] ?? json['page']);

    if (options.length < 2) {
      throw FormatException('题目 $fallbackId 的选项少于 2 个');
    }
    if (!options.contains(answer)) {
      throw FormatException('题目 $fallbackId 的答案不在选项中：$answer');
    }

    return Question(
      id: (json['id'] ?? fallbackId ?? '').toString(),
      chapter: (json['chapter'] ?? '未分类').toString(),
      knowledgePoint: (json['knowledgePoint'] ?? json['knowledge_point'] ?? '').toString(),
      type: type,
      stem: (json['stem'] ?? '').toString(),
      options: options,
      answer: answer,
      explanation: (json['explanation'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      sourcePage: page,
      frequency: frequency,
      baseWeight: frequency.weight,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'chapter': chapter,
        'knowledgePoint': knowledgePoint,
        'type': type.code,
        'stem': stem,
        'options': options,
        'answer': answer,
        'explanation': explanation,
        'source': source,
        'sourcePage': sourcePage,
        'frequency': frequency.code,
        'baseWeight': baseWeight,
      };

  static String _normalizeJudgeAnswer(String raw) {
    const truthy = <String>{'正确', '对', 'true', 't', 'yes', '√', '是'};
    const falsy = <String>{'错误', '错', 'false', 'f', 'no', '×', '否'};
    if (truthy.contains(raw.toLowerCase()) || truthy.contains(raw)) return '正确';
    if (falsy.contains(raw.toLowerCase()) || falsy.contains(raw)) return '错误';
    return raw;
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
