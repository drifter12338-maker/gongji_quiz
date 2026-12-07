import 'package:flutter/material.dart';

import '../models/question.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';

/// 一屏一题的背题页：直接显示题目、正确答案、解析和原文依据。
class StudyQuestionScreen extends StatefulWidget {
  const StudyQuestionScreen({
    super.key,
    required this.chapterTitle,
    required this.questions,
  });

  final String chapterTitle;
  final List<Question> questions;

  @override
  State<StudyQuestionScreen> createState() => _StudyQuestionScreenState();
}

class _StudyQuestionScreenState extends State<StudyQuestionScreen> {
  late final StorageService _storage = StorageService.instance;

  int _index = 0;

  List<Question> get _questions => widget.questions;
  Question get _current => _questions[_index];
  Set<String> get _studied => _storage.data.stats.studiedIds;

  Future<void> _toggle(Question question, bool value) async {
    await _storage.toggleStudied(question.id, value);
    if (mounted) setState(() {});
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0) return;
    if (next >= _questions.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final currentStudied = _studied.contains(_current.id);
    final progress = _questions.isEmpty ? 0.0 : (_index + 1) / _questions.length;
    final pageText =
        (_index + 1).toString() + ' / ' + _questions.length.toString();

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(
          widget.chapterTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                pageText,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A93A8),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: const Color(0xFFEDF0F7),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey<int>(_index),
                child: _StudyQuestionPage(
                  question: _current,
                  studied: currentStudied,
                  onToggle: (value) => _toggle(_current, value),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE7EBF5)),
                ),
              ),
              child: Row(
                children: <Widget>[
                  IconButton.filledTonal(
                    tooltip: '上一题',
                    onPressed: _index == 0 ? null : () => _go(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggle(_current, !currentStudied),
                        icon: Icon(
                          currentStudied
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                        ),
                        label: Text(currentStudied ? '已背' : '标记已背'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: currentStudied
                              ? const Color(0xFF2E9E7E)
                              : const Color(0xFF4F6BFF),
                          minimumSize: const Size(0, 44),
                          side: BorderSide(
                            color: currentStudied
                                ? const Color(0xFF9DD9C9)
                                : const Color(0xFFC9D4FF),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: _index == _questions.length - 1 ? '完成' : '下一题',
                    onPressed: () => _go(1),
                    icon: Icon(
                      _index == _questions.length - 1
                          ? Icons.check_rounded
                          : Icons.chevron_right_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyQuestionPage extends StatelessWidget {
  const _StudyQuestionPage({
    required this.question,
    required this.studied,
    required this.onToggle,
  });

  final Question question;
  final bool studied;
  final ValueChanged<bool> onToggle;

  Color get _frequencyColor => switch (question.frequency) {
        Frequency.high => const Color(0xFFE05B5B),
        Frequency.medium => const Color(0xFFE8963D),
        Frequency.low => const Color(0xFF7A8BA6),
      };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              TagPill(
                text: question.type.label,
                color: const Color(0xFF4F6BFF),
              ),
              TagPill(
                text: question.frequency.label,
                color: _frequencyColor,
              ),
              if (question.sourcePage > 0)
                TagPill(
                  text: '第 ' + question.sourcePage.toString() + ' 页',
                  color: const Color(0xFF6B7A99),
                  background: const Color(0xFFF2F4F9),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            question.stem,
            style: const TextStyle(
              fontSize: 19,
              height: 1.55,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B2340),
            ),
          ),
          const SizedBox(height: 18),
          ...List<Widget>.generate(
            question.options.length,
            (index) => _OptionTile(
              letter: String.fromCharCode(65 + index),
              text: question.options[index],
              correct: question.options[index] == question.answer,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: <Widget>[
                const Text(
                  '答案：',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF5D6880),
                  ),
                ),
                Text(
                  question.answer,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4F6BFF),
                  ),
                ),
                const Spacer(),
                Text(
                  studied ? '已标记' : '未标记',
                  style: TextStyle(
                    fontSize: 11,
                    color: studied
                        ? const Color(0xFF2E9E7E)
                        : const Color(0xFFB4BCCB),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            '题目解析',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B2340),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question.explanation,
            style: const TextStyle(
              fontSize: 14,
              height: 1.8,
              color: Color(0xFF3C4763),
            ),
          ),
          if (question.source.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            const Text(
              '原文依据',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF8A93A8),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              question.source,
              style: const TextStyle(
                fontSize: 12,
                height: 1.7,
                color: Color(0xFF8A93A8),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Center(
            child: Text(
              '使用下方按钮切换题目',
              style: TextStyle(
                fontSize: 11,
                color: const Color(0xFFB4BCCB),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: OutlinedButton.icon(
              onPressed: () => onToggle(!studied),
              icon: Icon(
                studied
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
              ),
              label: Text(studied ? '已背，继续下一题' : '标记为已背'),
              style: OutlinedButton.styleFrom(
                foregroundColor: studied
                    ? const Color(0xFF2E9E7E)
                    : const Color(0xFF4F6BFF),
                minimumSize: const Size(0, 44),
                side: BorderSide(
                  color: studied
                      ? const Color(0xFF9DD9C9)
                      : const Color(0xFFC9D4FF),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.correct,
  });

  final String letter;
  final String text;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: correct ? const Color(0xFFEFF4FF) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: correct ? const Color(0xFF4F6BFF) : const Color(0xFFE7EBF5),
          width: correct ? 1.2 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: correct ? const Color(0xFF4F6BFF) : const Color(0xFFF2F4F9),
              shape: BoxShape.circle,
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: correct ? Colors.white : const Color(0xFF5D6880),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: correct
                    ? const Color(0xFF1B2340)
                    : const Color(0xFF3C4763),
                fontWeight: correct ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (correct) ...<Widget>[
            const SizedBox(width: 8),
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF4F6BFF),
              size: 20,
            ),
          ],
        ],
      ),
    );
  }
}
