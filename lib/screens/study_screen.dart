import 'package:flutter/material.dart';

import '../models/question.dart';
import '../services/question_repository.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'study_question_screen.dart';

/// 背题模式入口：先选章节，再进入一屏一题的背题页。
class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  late final StorageService _storage = StorageService.instance;

  QuestionRepository get _repo => widget.repository;
  Set<String> get _studied => _storage.data.stats.studiedIds;

  int get _studiedInBank =>
      _studied.where((id) => _repo.byId.containsKey(id)).length;

  @override
  Widget build(BuildContext context) {
    final total = _repo.questions.length;
    final progress = total == 0 ? 0.0 : _studiedInBank / total;

    return Scaffold(
      appBar: AppBar(title: const Text('背题模式')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: <Widget>[
            _buildProgressCard(progress, total),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                const Text(
                  '选择章节',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2340),
                  ),
                ),
                const Spacer(),
                Text(
                  _repo.chapters.length.toString() + ' 个章节',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8A93A8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildChapterCard(
              title: '全部章节',
              subtitle: '按题库顺序逐题背',
              questions: _repo.questions,
              icon: Icons.auto_stories_rounded,
            ),
            const SizedBox(height: 10),
            ..._repo.chapters.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildChapterCard(
                  title: entry.key,
                  subtitle: '按顺序逐题背',
                  questions: entry.value,
                  icon: Icons.menu_book_rounded,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(double progress, int total) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.school_rounded, color: Color(0xFF4F6BFF)),
              const SizedBox(width: 8),
              const Text(
                '先选章节，再一题一题背',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B2340),
                ),
              ),
              const Spacer(),
              Text(
                '已背 $_studiedInBank / $total',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A93A8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFEDF0F7),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterCard({
    required String title,
    required String subtitle,
    required List<Question> questions,
    required IconData icon,
  }) {
    final studied = questions.where((q) => _studied.contains(q.id)).length;
    final count = questions.length;
    final progress = count == 0 ? 0.0 : studied / count;

    return AppCard(
      onTap: () => _openChapter(title, questions),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF3FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: const Color(0xFF4F6BFF), size: 22),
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
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B2340),
                        ),
                      ),
                    ),
                    Text(
                      '$count 题',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8A93A8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$subtitle · 已背 $studied',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF8A93A8),
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: const Color(0xFFEDF0F7),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF4F6BFF),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: Color(0xFFB4BCCB)),
        ],
      ),
    );
  }

  Future<void> _openChapter(String title, List<Question> questions) async {
    if (questions.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyQuestionScreen(
          chapterTitle: title,
          questions: questions,
        ),
      ),
    );
    if (mounted) setState(() {});
  }
}
