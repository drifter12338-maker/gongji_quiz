import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/quiz_engine.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class WrongBookScreen extends StatefulWidget {
  const WrongBookScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<WrongBookScreen> createState() => _WrongBookScreenState();
}

class _WrongBookScreenState extends State<WrongBookScreen> {
  late final StorageService _storage = StorageService.instance;

  QuestionRepository get _repo => widget.repository;
  Map<String, WrongRecord> get _wrongBook => _storage.data.wrongBook;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<WrongRecord>>{};
    for (final record in _wrongBook.values) {
      final question = _repo.byId[record.questionId];
      if (question == null) continue;
      grouped.putIfAbsent(question.chapter, () => <WrongRecord>[]).add(record);
    }
    final orderedChapters = <String>[
      ...kChapterOrder.where(grouped.containsKey),
      ...grouped.keys.where((c) => !kChapterOrder.contains(c)),
    ];
    final total = _wrongBook.length;

    return Scaffold(
      appBar: AppBar(title: const Text('错题本')),
      body: total == 0
          ? const EmptyState(
              icon: Icons.emoji_events,
              title: '错题本是空的',
              subtitle: '继续保持，答错的题会自动收进这里。',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: <Widget>[
                _buildHeader(total, orderedChapters.length),
                const SizedBox(height: 20),
                ...orderedChapters.map(
                  (chapter) => _buildChapterGroup(chapter, grouped[chapter]!),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader(int total, int chapterCount) {
    return AppCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFFE05B5B), Color(0xFFF08A5D)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                '共 ${total} 道错题',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '${chapterCount} 个章节',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '错题会累计错误次数，重做时仍然遵循“连续两轮答对才掌握”。',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFE05B5B),
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: () => _startWrong(_wrongBook.keys.toList()),
              child: const Text('重做全部错题'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterGroup(String chapter, List<WrongRecord> records) {
    final questions = records
        .map((r) => _repo.byId[r.questionId])
        .whereType<Question>()
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                chapter,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B2340),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${records.length} 题',
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
              ),
              const Spacer(),
              TextButton(
                onPressed: questions.isEmpty
                    ? null
                    : () => _startWrong(questions.map((q) => q.id).toList()),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  foregroundColor: const Color(0xFF4F6BFF),
                ),
                child: const Text('重做本章', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...records.map(_buildWrongItem),
        ],
      ),
    );
  }

  Widget _buildWrongItem(WrongRecord record) {
    final question = _repo.byId[record.questionId];
    if (question == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            iconColor: const Color(0xFF4F6BFF),
            collapsedIconColor: const Color(0xFFB4BCCB),
            title: Text(
              question.stem,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1B2340),
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  TagPill(
                    text: question.type.label,
                    color: const Color(0xFF4F6BFF),
                  ),
                  TagPill(
                    text: '错 ${record.wrongCount} 次',
                    color: const Color(0xFFE05B5B),
                  ),
                  TagPill(
                    text: question.knowledgePoint,
                    color: const Color(0xFF6B7A99),
                    background: const Color(0xFFF2F4F9),
                  ),
                ],
              ),
            ),
            children: <Widget>[
              const Divider(height: 20),
              _labeledText('正确答案', question.answer, const Color(0xFF2E9E7E)),
              const SizedBox(height: 12),
              _labeledText('解析', question.explanation, const Color(0xFF3C4763)),
              if (question.source.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _labeledText('原文依据', question.source, const Color(0xFF6B7A99)),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _startWrong(<String>[question.id]),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('重做这道题'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labeledText(String label, String text, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF8A93A8),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: TextStyle(fontSize: 13, height: 1.6, color: color),
        ),
      ],
    );
  }

  Future<void> _startWrong(List<String> ids) async {
    final validIds =
        ids.where((id) => _repo.byId.containsKey(id)).toSet().toList();
    if (validIds.isEmpty) return;
    final active = _storage.data.session;
    if (active != null && !active.completed) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('切换练习'),
          content: const Text('还有一个未完成的练习，重做错题会覆盖它，确定继续吗？'),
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
      questionIds: validIds,
      mode: QuizMode.wrong,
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
}
