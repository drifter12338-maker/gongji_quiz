import 'dart:async';

import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/quiz_engine.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.repository,
    required this.session,
  });

  final QuestionRepository repository;
  final QuizSession session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final StorageService _storage = StorageService.instance;
  late final QuizEngine _engine;
  final ScrollController _scrollController = ScrollController();

  Question? _question;
  SubmitResult? _result;
  String? _selected;
  Timer? _autoTimer;
  bool _submitting = false;
  bool _navigating = false;

  QuizSession get _session => widget.session;
  AppSettings get _settings => _storage.data.settings;

  @override
  void initState() {
    super.initState();
    _engine = QuizEngine(bank: widget.repository.byId, session: _session);
    _question = _engine.start();

    // 恢复“已提交但尚未点下一题”的反馈界面
    if (_session.hasPendingAnswer && _question != null) {
      final state = _session.states[_question!.id] ??
          QuestionState.initial(_question!);
      final selected = _session.pendingSelection!;
      _result = SubmitResult(
        question: _question!,
        selected: selected,
        correct: _session.pendingCorrect ?? (selected == _question!.answer),
        state: state,
      );
      _selected = selected;
    }

    if (_session.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goResult());
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _scrollController.dispose();
    unawaited(_storage.saveSession(_session));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final question = _question;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          question == null
              ? '刷题'
              : '${question.chapter} · ${question.type.label}',
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '已掌握 ${_session.masteredCount}/${_session.totalQuestions}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
            ),
          ),
        ],
      ),
      body: question == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                _buildProgressHeader(),
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: <Widget>[
                      _buildQuestionCard(question),
                      const SizedBox(height: 14),
                      ..._buildOptions(question),
                      if (_result != null) ...<Widget>[
                        const SizedBox(height: 16),
                        _buildFeedback(_result!),
                      ],
                    ],
                  ),
                ),
                _buildBottomBar(),
              ],
            ),
    );
  }

  Widget _buildProgressHeader() {
    final answered = _session.answeredCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                _result == null ? '第 ${answered + 1} 次作答' : '本次第 ${answered} 次作答',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4F6BFF),
                ),
              ),
              const Spacer(),
              Text(
                '掌握进度 ${(_session.masteryProgress * 100).round()}%',
                style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: _session.masteryProgress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE7EBF5),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Question question) {
    final freqColor = switch (question.frequency) {
      Frequency.high => const Color(0xFFE05B5B),
      Frequency.medium => const Color(0xFFE8963D),
      Frequency.low => const Color(0xFF7A8BA6),
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              TagPill(
                text: question.type.label,
                color: const Color(0xFF4F6BFF),
                icon: question.isJudge
                    ? Icons.rule
                    : Icons.radio_button_checked,
              ),
              TagPill(
                text: question.frequency.label,
                color: freqColor,
                icon: Icons.bolt,
              ),
              TagPill(
                text: question.knowledgePoint,
                color: const Color(0xFF6B7A99),
                background: const Color(0xFFF2F4F9),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            question.stem,
            style: const TextStyle(
              fontSize: 19,
              height: 1.55,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B2340),
            ),
          ),
          if (question.isJudge) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              '请判断下列说法是否正确',
              style: TextStyle(fontSize: 12, color: Color(0xFF9AA3B5)),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildOptions(Question question) {
    final letters = <String>['A', 'B', 'C', 'D', 'E', 'F'];
    final widgets = <Widget>[];
    for (var i = 0; i < question.options.length; i++) {
      final option = question.options[i];
      final status = _statusOf(question, option, i);
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _OptionTile(
            label: letters.length > i ? letters[i] : '${i + 1}',
            text: option,
            status: status,
            isJudge: question.isJudge,
            onTap: _result == null ? () => _select(option) : null,
          ),
        ),
      );
    }
    return widgets;
  }

  _OptionStatus _statusOf(Question question, String option, int index) {
    final result = _result;
    if (result == null) {
      return _selected == option ? _OptionStatus.selected : _OptionStatus.idle;
    }
    if (option == question.answer) return _OptionStatus.correct;
    if (option == result.selected) return _OptionStatus.wrong;
    return _OptionStatus.muted;
  }

  Widget _buildFeedback(SubmitResult result) {
    final question = result.question;
    final mastered = result.state.mastered;
    final isCorrect = result.correct;
    final accent = isCorrect ? const Color(0xFF2E9E7E) : const Color(0xFFD64545);
    final background = isCorrect ? const Color(0xFFEFF9F5) : const Color(0xFFFFF2F2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withOpacity(0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    isCorrect ? Icons.check_circle : Icons.cancel,
                    color: accent,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isCorrect ? '回答正确' : '回答错误',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!isCorrect) ...<Widget>[
                Text(
                  '正确答案：${question.answer}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2340),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '你的答案：${result.selected}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF7A8499)),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                isCorrect
                    ? (mastered
                        ? '连续答对 2 轮，这道题本次任务不再出现 🎉'
                        : '连续答对 ${result.state.streak} 轮，再答对一次即可掌握')
                    : '连续答对已重置。这道题会重新进入待出题池，直到连续两轮答对。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(Icons.lightbulb_outline,
                      size: 18, color: Color(0xFFE8963D)),
                  SizedBox(width: 6),
                  Text(
                    '解析',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B2340),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                question.explanation,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.65,
                  color: Color(0xFF3C4763),
                ),
              ),
              if (question.source.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F9FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Row(
                        children: <Widget>[
                          Icon(Icons.menu_book,
                              size: 15, color: Color(0xFF4F6BFF)),
                          SizedBox(width: 5),
                          Text(
                            '原文依据',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4F6BFF),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        question.source,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: Color(0xFF6B7A99),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    final hasResult = _result != null;
    final waitingAuto = hasResult && _result!.correct && _settings.autoNext;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEDF0F7))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: hasResult
                ? (_submitting ? null : _goNext)
                : (_selected == null || _submitting ? null : _submit),
            child: Text(
              hasResult
                  ? (_willFinish
                      ? '查看本次结果'
                      : (waitingAuto ? '下一题 · 即将自动跳转' : '下一题'))
                  : (_submitting ? '提交中…' : '提交答案'),
            ),
          ),
        ),
      ),
    );
  }

  bool get _willFinish =>
      _session.pool.isEmpty && _session.reviewPool.isEmpty;

  void _select(String option) {
    if (_result != null) return;
    setState(() => _selected = option);
  }

  Future<void> _submit() async {
    if (_submitting || _result != null || _selected == null) return;
    final result = _engine.submit(_selected!);
    if (result == null) return;

    setState(() => _result = result);
    _scrollToBottom();

    await _storage.recordAnswer(result.question, result.correct);
    if (!result.correct) {
      await _storage.updateMastery(result.question.id, mastered: false);
    } else if (result.state.mastered) {
      await _storage.updateMastery(result.question.id, mastered: true);
    }
    await _storage.saveSession(_session);

    if (!mounted) return;
    if (result.correct && _settings.autoNext) {
      _autoTimer?.cancel();
      _autoTimer = Timer(const Duration(milliseconds: 1100), _goNext);
    }
  }

  Future<void> _goNext() async {
    if (_navigating || _result == null) return;
    _autoTimer?.cancel();
    final next = _engine.next();
    await _storage.saveSession(_session);
    if (!mounted) return;

    if (_session.completed) {
      await _goResult();
      return;
    }
    setState(() {
      _question = next;
      _result = null;
      _selected = null;
      _submitting = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _goResult() async {
    if (_navigating) return;
    _navigating = true;
    _autoTimer?.cancel();
    if (_session.mode == QuizMode.daily) {
      final task = _storage.data.dailyTask;
      if (task != null) {
        task.completed = true;
        await _storage.saveDailyTask(task);
      }
    }
    await _storage.saveSession(_session);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          repository: widget.repository,
          session: _session,
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }
}

enum _OptionStatus { idle, selected, correct, wrong, muted }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.text,
    required this.status,
    required this.isJudge,
    this.onTap,
  });

  final String label;
  final String text;
  final _OptionStatus status;
  final bool isJudge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Color border;
    Color background;
    Color foreground;
    IconData? trailing;
    switch (status) {
      case _OptionStatus.selected:
        border = const Color(0xFF4F6BFF);
        background = const Color(0xFFF0F3FF);
        foreground = const Color(0xFF4F6BFF);
        trailing = Icons.radio_button_checked;
        break;
      case _OptionStatus.correct:
        border = const Color(0xFF2E9E7E);
        background = const Color(0xFFEFF9F5);
        foreground = const Color(0xFF2E9E7E);
        trailing = Icons.check_circle;
        break;
      case _OptionStatus.wrong:
        border = const Color(0xFFD64545);
        background = const Color(0xFFFFF2F2);
        foreground = const Color(0xFFD64545);
        trailing = Icons.cancel;
        break;
      case _OptionStatus.muted:
        border = const Color(0xFFEDF0F7);
        background = Colors.white;
        foreground = const Color(0xFF9AA3B5);
        trailing = null;
        break;
      case _OptionStatus.idle:
        border = const Color(0xFFE7EBF5);
        background = Colors.white;
        foreground = const Color(0xFF6B7A99);
        trailing = null;
        break;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.4),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: status == _OptionStatus.idle
                      ? const Color(0xFFF2F4F9)
                      : foreground.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: isJudge && status != _OptionStatus.idle
                    ? Icon(
                        text == '正确'
                            ? Icons.check
                            : Icons.close,
                        size: 18,
                        color: foreground,
                      )
                    : Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: status == _OptionStatus.idle
                              ? const Color(0xFF8A93A8)
                              : foreground,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    fontWeight: status == _OptionStatus.selected ||
                            status == _OptionStatus.correct
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: status == _OptionStatus.muted
                        ? const Color(0xFF9AA3B5)
                        : const Color(0xFF1B2340),
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                Icon(trailing, size: 20, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
