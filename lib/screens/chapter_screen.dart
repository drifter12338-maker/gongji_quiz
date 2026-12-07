import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/quiz_engine.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class ChapterScreen extends StatefulWidget {
  const ChapterScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  late final StorageService _storage = StorageService.instance;

  QuestionRepository get _repo => widget.repository;
  Set<String> get _mastered => _storage.data.stats.masteredIds;

  @override
  Widget build(BuildContext context) {
    final chapters = _repo.chapters.entries.toList();
    final unmastered = _repo.unmastered(_mastered);
    return Scaffold(
      appBar: AppBar(title: const Text('章节练习')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          _buildAllCard(unmastered.length),
          const SizedBox(height: 20),
          const SectionTitle('按章节攻克'),
          ...chapters.map((entry) {
            final all = entry.value;
            final mastered = all.where((q) => _mastered.contains(q.id)).length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ChapterTile(
                chapter: entry.key,
                total: all.length,
                mastered: mastered,
                onTap: () => _startChapter(entry.key, all, mastered),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAllCard(int unmasteredCount) {
    final total = _repo.questions.length;
    final mastered = total - unmasteredCount;
    return AppCard(
      onTap: () => _startAll(unmasteredCount),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF4F6BFF), Color(0xFF6E7BFF)],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.shuffle, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  '全部章节',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '未掌握 ${unmasteredCount} 题 · 已掌握 ${mastered}/${total}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.white),
        ],
      ),
    );
  }

  Future<void> _startAll(int unmasteredCount) async {
    if (unmasteredCount == 0) {
      final again = await _askAgain('全部章节都已掌握，是否把全部题目再练一遍？');
      if (again != true) return;
      await _launch(
        _repo.questions.map((q) => q.id).toList(),
        QuizMode.all,
        null,
      );
      return;
    }
    await _launch(
      _repo.unmastered(_mastered).map((q) => q.id).toList(),
      QuizMode.all,
      null,
    );
  }

  Future<void> _startChapter(String chapter, List<Question> all, int mastered) async {
    final pool = all.where((q) => !_mastered.contains(q.id)).toList();
    if (pool.isEmpty) {
      final again = await _askAgain('「${chapter}」已全部掌握，是否再练一遍？');
      if (again != true) return;
      await _launch(all.map((q) => q.id).toList(), QuizMode.chapter, chapter);
      return;
    }
    await _launch(pool.map((q) => q.id).toList(), QuizMode.chapter, chapter);
  }

  Future<void> _launch(List<String> ids, QuizMode mode, String? chapter) async {
    if (ids.isEmpty) return;
    final active = _storage.data.session;
    if (active != null && !active.completed) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('切换练习'),
          content: const Text('还有一个未完成的练习，开始新练习会覆盖它，确定继续吗？'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('继续'),
            ),
          ],
        ),
      );
      if (go != true) return;
    }
    final session = QuizEngine.createSession(
      bank: _repo.byId,
      questionIds: ids,
      mode: mode,
      chapter: chapter,
    );
    await _storage.saveSession(session);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          repository: _repo,
          session: session,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<bool?> _askAgain(String message) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('已经掌握'),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('不了'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('再练一遍'),
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.total,
    required this.mastered,
    required this.onTap,
  });

  final String chapter;
  final int total;
  final int mastered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : mastered / total;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              mastered == total && total > 0
                  ? Icons.verified
                  : Icons.menu_book,
              size: 20,
              color: const Color(0xFF4F6BFF),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        chapter,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B2340),
                        ),
                      ),
                    ),
                    Text(
                      '${mastered}/${total}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8A93A8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: const Color(0xFFEDF0F7),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: Color(0xFFB4BCCB)),
        ],
      ),
    );
  }
}
