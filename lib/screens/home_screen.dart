import 'dart:math';

import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/quiz_engine.dart';
import '../services/app_update_service.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import '../widgets/update_dialog.dart';
import 'chapter_screen.dart';
import 'quiz_screen.dart';
import 'settings_screen.dart';
import 'study_screen.dart';
import 'stats_screen.dart';
import 'wrong_book_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final StorageService _storage = StorageService.instance;
  late final AppUpdateService _updateService = AppUpdateService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdates());
  }

  Future<void> _checkForUpdates() async {
    final update = await _updateService.checkForUpdate();
    if (!mounted || update == null) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    await showAppUpdateDialog(
      context,
      update: update,
      service: _updateService,
    );
  }

  QuestionRepository get _repo => widget.repository;
  AppData get _data => _storage.data;
  AppStats get _stats => _data.stats;

  QuizSession? get _activeSession {
    final session = _data.session;
    if (session == null || session.completed) return null;
    return session;
  }

  QuizSession? get _dailySession {
    final session = _activeSession;
    return session != null && session.mode == QuizMode.daily ? session : null;
  }

  QuizSession? get _otherSession {
    final session = _activeSession;
    return session != null && session.mode != QuizMode.daily ? session : null;
  }

  bool get _dailyCompleted {
    if (_dailySession != null) return false;
    final task = _data.dailyTask;
    if (task == null) return false;
    return task.date == DailyTask.dateKey(DateTime.now()) && task.completed;
  }

  int get _dailyTotal {
    final session = _dailySession;
    if (session != null) return session.totalQuestions;
    final task = _data.dailyTask;
    if (task != null && task.date == DailyTask.dateKey(DateTime.now())) {
      return task.questionIds.length;
    }
    return _data.settings.dailyTarget;
  }

  int get _dailyMastered {
    final session = _dailySession;
    if (session != null) return session.masteredCount;
    if (_dailyCompleted) return _dailyTotal;
    return 0;
  }

  double get _dailyProgress {
    if (_dailyCompleted) return 1.0;
    if (_dailyTotal == 0) return 0.0;
    return (_dailyMastered / _dailyTotal).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            _buildHeader(),
            const SizedBox(height: 18),
            _buildTodayCard(),
            const SizedBox(height: 12),
            _buildStudyEntry(),
            if (_otherSession != null) ...<Widget>[
              const SizedBox(height: 14),
              _buildResumeCard(_otherSession!),
            ],
            const SizedBox(height: 16),
            _buildQuickStats(),
            const SizedBox(height: 22),
            const SectionTitle('专项练习'),
            _buildFeatureGrid(),
            const SizedBox(height: 22),
            const SectionTitle('题库'),
            _buildBankCard(),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                '离线题库 · 进度仅保存在本机',
                style: TextStyle(fontSize: 11, color: Color(0xFFA5AEC1)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                '公基刷题',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1B2340),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _todayLabel(),
                style: const TextStyle(fontSize: 13, color: Color(0xFF8A93A8)),
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: IconButton(
            tooltip: '设置',
            onPressed: _openSettings,
            icon: const Icon(Icons.tune, color: Color(0xFF1B2340)),
          ),
        ),
      ],
    );
  }

  Widget _buildTodayCard() {
    final completed = _dailyCompleted;
    final progress = _dailyProgress;
    return AppCard(
      padding: EdgeInsets.zero,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF4F6BFF), Color(0xFF7A5CFF)],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Text(
                  '今日任务',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    completed ? '已完成' : '每日 ${_dailyTotal} 题',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                const Spacer(),
                Icon(
                  completed ? Icons.verified : Icons.local_fire_department,
                  color: Colors.white.withOpacity(0.9),
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              completed
                  ? '今天的任务已完成，继续保持！'
                  : (_dailySession != null
                      ? '已掌握 ${_dailyMastered} / ${_dailyTotal} 题，继续加油'
                      : '连续两轮答对才算掌握，重点题会反复出现'),
              style: TextStyle(
                color: Colors.white.withOpacity(0.86),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.22),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF4F6BFF),
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: _startDaily,
                child: Text(
                  completed
                      ? '再练一组'
                      : (_dailySession != null ? '继续今日任务' : '开始今日任务'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudyEntry() {
    final total = _repo.questions.length;
    final studied =
        _stats.studiedIds.where((id) => _repo.byId.containsKey(id)).length;
    return AppCard(
      onTap: _openStudy,
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF9F5),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.school, color: Color(0xFF2E9E7E)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '背题模式',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2340),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '先选章节，再一题一题看答案和解析',
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '已背 $studied/$total',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8A93A8),
                ),
              ),
              const SizedBox(height: 2),
              const Icon(Icons.chevron_right, color: Color(0xFFB4BCCB)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResumeCard(QuizSession session) {
    final title = switch (session.mode) {
      QuizMode.chapter => session.chapter ?? '章节练习',
      QuizMode.wrong => '错题重做',
      QuizMode.all => '全部章节',
      QuizMode.daily => '今日任务',
    };
    return AppCard(
      onTap: () => _openQuiz(session),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.play_arrow, color: Color(0xFF4F6BFF)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  '继续上次练习',
                  style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
                ),
                const SizedBox(height: 3),
                Text(
                  '${title} · 已掌握 ${session.masteredCount}/${session.totalQuestions}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2340),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFFB4BCCB)),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: StatChip(
              icon: Icons.local_fire_department,
              value: '${_stats.streakDays} 天',
              label: '连续学习',
              color: const Color(0xFFFF8A3D),
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: StatChip(
              icon: Icons.check_circle_outline,
              value: '${_stats.todayAnswered} 题',
              label: '今日已练',
              color: const Color(0xFF4F6BFF),
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: StatChip(
              icon: Icons.percent,
              value: '${(_stats.accuracy * 100).toStringAsFixed(0)}%',
              label: '累计正确率',
              color: const Color(0xFF2E9E7E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() => Container(
        width: 1,
        height: 38,
        color: const Color(0xFFEDF0F7),
      );

  Widget _buildFeatureGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: <Widget>[
        _featureCard(
          icon: Icons.menu_book,
          color: const Color(0xFF4F6BFF),
          title: '章节练习',
          subtitle: '按章节逐个攻克',
          onTap: _openChapters,
        ),
        _featureCard(
          icon: Icons.error_outline,
          color: const Color(0xFFE05B5B),
          title: '错题本',
          subtitle: '${_data.wrongBook.length} 道待攻克',
          onTap: _openWrongBook,
        ),
        _featureCard(
          icon: Icons.insights,
          color: const Color(0xFF2E9E7E),
          title: '学习统计',
          subtitle: '掌握度与正确率',
          onTap: _openStats,
        ),
        _featureCard(
          icon: Icons.tune,
          color: const Color(0xFF8A63D2),
          title: '设置',
          subtitle: '每日题量与偏好',
          onTap: _openSettings,
        ),
      ],
    );
  }

  Widget _featureCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B2340),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankCard() {
    final mastered = _stats.masteredIds.length;
    final total = _repo.questions.length;
    return AppCard(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.auto_stories, color: Color(0xFF4F6BFF)),
              const SizedBox(width: 10),
              const Text(
                '公共基础知识题库',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B2340),
                ),
              ),
              const Spacer(),
              Text(
                '已掌握 $mastered / $total',
                style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: total == 0 ? 0.0 : mastered / total,
              minHeight: 7,
              backgroundColor: const Color(0xFFEDF0F7),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Text(
                '${_repo.chapters.length} 个章节',
                style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
              const SizedBox(width: 14),
              const Text(
                '来源：公共基础知识学霸笔记',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    const weekdays = <String>['一', '二', '三', '四', '五', '六', '日'];
    return '${now.month} 月 ${now.day} 日 · 星期${weekdays[now.weekday - 1]}';
  }

  Future<void> _startDaily() async {
    final active = _activeSession;
    if (active != null && active.mode == QuizMode.daily) {
      await _openQuiz(active);
      return;
    }
    if (active != null) {
      final replace = await _confirm(
        title: '切换任务',
        message: '还有一个未完成的「${_modeName(active)}」任务，开始今日任务会覆盖它，确定继续吗？',
      );
      if (replace != true) return;
    }

    final today = DailyTask.dateKey(DateTime.now());
    var task = _data.dailyTask;
    if (task == null || task.date != today || task.completed) {
      final unmastered = _repo.unmastered(_stats.masteredIds);
      final candidates = unmastered.isEmpty ? _repo.questions : unmastered;
      final picked = _repo.weightedSample(
        candidates,
        _data.settings.dailyTarget,
        Random(),
      );
      task = DailyTask(
        date: today,
        questionIds: picked.map((q) => q.id).toList(),
        completed: false,
      );
      await _storage.saveDailyTask(task);
    }

    final session = QuizEngine.createSession(
      bank: _repo.byId,
      questionIds: task!.questionIds,
      mode: QuizMode.daily,
    );
    await _storage.saveSession(session);
    if (!mounted) return;
    await _openQuiz(session);
  }

  Future<void> _openQuiz(QuizSession session) async {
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

  Future<void> _openStudy() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyScreen(repository: _repo),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openChapters() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChapterScreen(repository: _repo),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openWrongBook() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WrongBookScreen(repository: _repo),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openStats() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatsScreen(repository: _repo),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(repository: _repo),
      ),
    );
    if (mounted) setState(() {});
  }

  String _modeName(QuizSession session) {
    return switch (session.mode) {
      QuizMode.daily => '今日任务',
      QuizMode.chapter => session.chapter ?? '章节练习',
      QuizMode.wrong => '错题重做',
      QuizMode.all => '全部章节',
    };
  }

  Future<bool?> _confirm({required String title, required String message}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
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
  }
}
