import 'dart:math';

import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/quiz_engine.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.repository,
    required this.session,
  });

  final QuestionRepository repository;
  final QuizSession session;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final StorageService _storage = StorageService.instance;
  bool _restarting = false;

  QuizSession get _session => widget.session;

  int get _seconds {
    if (_session.elapsedSeconds > 0) return _session.elapsedSeconds;
    return DateTime.now().difference(_session.startedAt).inSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final accuracy = (_session.accuracy * 100).round();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('本次结果'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            _buildHero(accuracy),
            const SizedBox(height: 16),
            _buildStats(),
            const SizedBox(height: 14),
            _buildSummary(),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _restarting ? null : _restart,
              child: Text(_restarting ? '准备中…' : '继续巩固'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('返回首页'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(int accuracy) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF4F6BFF), Color(0xFF7A5CFF)],
      ),
      child: Column(
        children: <Widget>[
          SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 132,
                  height: 132,
                  child: CircularProgressIndicator(
                    value: _session.totalQuestions == 0
                        ? 0.0
                        : _session.masteredCount / _session.totalQuestions,
                    strokeWidth: 10,
                    backgroundColor: Colors.white.withOpacity(0.22),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${accuracy}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      '本次正确率',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _session.wrongQuestionCount == 0 ? '太棒了，全部掌握！' : '本次任务完成',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '已掌握 ${_session.masteredCount} / ${_session.totalQuestions} 题 · 累计作答 ${_session.answeredCount} 次',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      children: <Widget>[
        Expanded(
          child: _statCard(
            icon: Icons.layers,
            color: const Color(0xFF4F6BFF),
            value: '${_session.totalQuestions}',
            label: '本次题量',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.error_outline,
            color: const Color(0xFFE05B5B),
            value: '${_session.wrongQuestionCount}',
            label: '错题数',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.timer,
            color: const Color(0xFF2E9E7E),
            value: formatSeconds(_seconds),
            label: '用时',
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B2340),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final wrong = _session.wrongQuestionCount;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '本次任务回顾',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B2340),
            ),
          ),
          const SizedBox(height: 12),
          _row('作答次数', '${_session.answeredCount} 次'),
          _row('答对次数', '${_session.correctCount} 次'),
          _row('连续答对达标', '${_session.masteredCount} 题'),
          _row('本次出现过错题', '${wrong} 题'),
          if (wrong > 0) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              '答错的题已自动加入错题本，并重新进入待出题池，直到连续两轮答对。',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF8A93A8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF8A93A8)),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B2340),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _restart() async {
    setState(() => _restarting = true);
    final mastered = _storage.data.stats.masteredIds;
    List<String> ids = <String>[];

    switch (_session.mode) {
      case QuizMode.daily:
        final dailyPool = widget.repository.unmastered(mastered);
        final dailySource =
            dailyPool.isEmpty ? widget.repository.questions : dailyPool;
        ids = widget.repository
            .weightedSample(
              dailySource,
              _storage.data.settings.dailyTarget,
              Random(),
            )
            .map((q) => q.id)
            .toList();
        break;
      case QuizMode.chapter:
        final chapter = _session.chapter;
        final all = chapter == null
            ? widget.repository.questions
            : widget.repository.byChapter(chapter);
        final chapterPool =
            all.where((q) => !mastered.contains(q.id)).toList();
        final chapterSource = chapterPool.isEmpty ? all : chapterPool;
        ids = chapterSource.map((q) => q.id).toList();
        break;
      case QuizMode.wrong:
        ids = _storage.data.wrongBook.keys
            .where(widget.repository.byId.containsKey)
            .toList();
        break;
      case QuizMode.all:
        final allPool = widget.repository.unmastered(mastered);
        final allSource =
            allPool.isEmpty ? widget.repository.questions : allPool;
        ids = allSource.map((q) => q.id).toList();
        break;
    }

    if (ids.isEmpty) {
      if (!mounted) return;
      setState(() => _restarting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没有可继续巩固的题目，先去错题本看看吧')),
      );
      return;
    }

    final session = QuizEngine.createSession(
      bank: widget.repository.byId,
      questionIds: ids,
      mode: _session.mode,
      chapter: _session.chapter,
    );
    await _storage.saveSession(session);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          repository: widget.repository,
          session: session,
        ),
      ),
    );
  }
}
