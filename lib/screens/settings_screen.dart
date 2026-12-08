import 'package:flutter/material.dart';

import '../services/question_repository.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final StorageService _storage = StorageService.instance;
  late int _dailyTarget;
  late bool _autoNext;

  @override
  void initState() {
    super.initState();
    _dailyTarget = _storage.data.settings.dailyTarget;
    _autoNext = _storage.data.settings.autoNext;
  }

  @override
  void dispose() {
    _storage.data.settings
      ..dailyTarget = _dailyTarget
      ..autoNext = _autoNext;
    _storage.saveSettings();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          const SectionTitle('每日任务'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Text(
                      '每日题量',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B2340),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_dailyTarget} 题',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4F6BFF),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  '每日任务会从所有未掌握题中按权重抽取，修改后从下一次任务开始生效。',
                  style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8), height: 1.5),
                ),
                Slider(
                  value: _dailyTarget.toDouble(),
                  min: 5,
                  max: 100,
                  divisions: 19,
                  label: '${_dailyTarget} 题',
                  onChanged: (value) {
                    setState(() => _dailyTarget = (value / 5).round() * 5);
                  },
                  onChangeEnd: (value) async {
                    final target = (value / 5).round() * 5;
                    setState(() => _dailyTarget = target);
                    _storage.data.settings.dailyTarget = target;
                    await _storage.saveSettings();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('答题偏好'),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile.adaptive(
              value: _autoNext,
              onChanged: (value) async {
                setState(() => _autoNext = value);
                _storage.data.settings.autoNext = value;
                await _storage.saveSettings();
              },
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: const Text(
                '答对后自动下一题',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1B2340),
                ),
              ),
              subtitle: const Text(
                '答错时不会自动跳转，必须点击“下一题”查看解析。',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
              ),
              activeColor: const Color(0xFF4F6BFF),
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('数据管理'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: const Icon(Icons.restart_alt, color: Color(0xFFE05B5B)),
                  title: const Text(
                    '清空学习进度',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    '删除会话、统计、错题本与掌握状态，保留设置',
                    style: TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
                  ),
                  onTap: _clearProgress,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: const Icon(Icons.delete_outline, color: Color(0xFFE8963D)),
                  title: const Text(
                    '重置错题本',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    '只清空错题记录，不影响统计与掌握状态',
                    style: TextStyle(fontSize: 11, color: Color(0xFF8A93A8)),
                  ),
                  onTap: _resetWrongBook,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('题库信息'),
          AppCard(
            child: Column(
              children: <Widget>[
                _infoRow('题目总数', '${widget.repository.questions.length} 题'),
                _infoRow('覆盖章节', '${widget.repository.chapters.length} 个'),
                _infoRow('题库来源', '公共基础知识学霸笔记（PDF）'),
                _infoRow('应用版本', '1.4.1'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('刷题规则'),
          const AppCard(
            child: Text(
              '· 每道题需要连续两轮答对才算本次掌握，之后本次任务不再出现。\n'
              '· 答错会重置连续答对次数、动态权重 +2，并重新进入待出题池。\n'
              '· 答对一次的题进入第二轮复习池，优先再次出现。\n'
              '· 高频 / 中频 / 低频题的基础权重分别为 3 / 2 / 1，按权重随机抽取。\n'
              '· 所有进度保存在本机，卸载应用会一并删除。',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.9,
                color: Color(0xFF5D6880),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              '公基刷题 · 离线版',
              style: TextStyle(fontSize: 11, color: Color(0xFFA5AEC1)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A93A8)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1B2340),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空学习进度'),
        content: const Text('会话、错题本、统计和掌握状态都会被删除，且无法恢复。设置会保留，确定继续吗？'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE05B5B)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _storage.clearProgress();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('学习进度已清空')),
    );
  }

  Future<void> _resetWrongBook() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重置错题本'),
        content: const Text('所有错题记录会被删除，统计和掌握状态不受影响。确定继续吗？'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE8963D)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确认重置'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _storage.resetWrongBook();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('错题本已重置')),
    );
  }
}
