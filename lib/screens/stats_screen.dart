import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../services/question_repository.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.repository});

  final QuestionRepository repository;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final StorageService _storage = StorageService.instance;

  QuestionRepository get _repo => widget.repository;
  AppStats get _stats => _storage.data.stats;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学习统计')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          _buildOverview(),
          const SizedBox(height: 22),
          const SectionTitle('最近 7 天'),
          _buildWeekChart(),
          const SizedBox(height: 22),
          const SectionTitle('章节掌握度'),
          ..._buildChapterStats(),
          const SizedBox(height: 22),
          const SectionTitle('高频 / 中频 / 低频'),
          _buildFrequencyStats(),
          const SizedBox(height: 18),
          if (_stats.totalAnswered == 0)
            const Text(
              '还没有答题记录。完成一次今日任务后，这里会显示你的学习数据。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF8A93A8)),
            ),
        ],
      ),
    );
  }

  Widget _buildOverview() {
    final items = <_OverviewItem>[
      _OverviewItem(
        Icons.edit_note,
        '${_stats.totalAnswered}',
        '累计答题',
        const Color(0xFF4F6BFF),
      ),
      _OverviewItem(
        Icons.percent,
        '${(_stats.accuracy * 100).toStringAsFixed(1)}%',
        '累计正确率',
        const Color(0xFF2E9E7E),
      ),
      _OverviewItem(
        Icons.local_fire_department,
        '${_stats.streakDays} 天',
        '连续学习',
        const Color(0xFFFF8A3D),
      ),
      _OverviewItem(
        Icons.today,
        '${_stats.todayAnswered}',
        '今日答题',
        const Color(0xFF8A63D2),
      ),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      children: items.map((item) {
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.value,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1B2340),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8A93A8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWeekChart() {
    final now = DateTime.now();
    final days = List<DateTime>.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)),
    );
    final values = days
        .map((d) => _stats.dailyAnswered[DailyTask.dateKey(d)] ?? 0)
        .toList();
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    const weekLabels = <String>['一', '二', '三', '四', '五', '六', '日'];

    return AppCard(
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 112,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List<Widget>.generate(7, (i) {
                final value = values[i];
                final ratio = maxValue == 0 ? 0.0 : value / maxValue;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        value == 0 ? '' : '$value',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF8A93A8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 62 * ratio + (value == 0 ? 3.0 : 6.0),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: value == 0
                              ? const Color(0xFFEDF0F7)
                              : const Color(0xFF4F6BFF),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List<Widget>.generate(7, (i) {
              final day = days[i];
              final isToday = i == 6;
              return Expanded(
                child: Text(
                  isToday ? '今天' : '周${weekLabels[day.weekday - 1]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                    color: isToday
                        ? const Color(0xFF4F6BFF)
                        : const Color(0xFF9AA3B5),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChapterStats() {
    final widgets = <Widget>[];
    for (final entry in _repo.chapters.entries) {
      final total = entry.value.length;
      final mastered = entry.value.where((q) => _stats.masteredIds.contains(q.id)).length;
      final answered = _stats.chapterAnswered[entry.key] ?? 0;
      final correct = _stats.chapterCorrect[entry.key] ?? 0;
      final rate = answered == 0 ? 0.0 : correct / answered;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        entry.key,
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
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4F6BFF),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '正确率 ${(rate * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8A93A8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0.0 : mastered / total,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFEDF0F7),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Color(0xFF4F6BFF)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _buildFrequencyStats() {
    final specs = <_FrequencyItem>[
      _FrequencyItem(Frequency.high, '高频', const Color(0xFFE05B5B)),
      _FrequencyItem(Frequency.medium, '中频', const Color(0xFFE8963D)),
      _FrequencyItem(Frequency.low, '低频', const Color(0xFF7A8BA6)),
    ];
    return Row(
      children: specs.map((spec) {
        final answered = _stats.freqAnswered[spec.frequency.code] ?? 0;
        final correct = _stats.freqCorrect[spec.frequency.code] ?? 0;
        final rate = answered == 0 ? 0.0 : correct / answered;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: spec.frequency == Frequency.low ? 0.0 : 10.0),
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Column(
                children: <Widget>[
                  TagPill(text: spec.label, color: spec.color),
                  const SizedBox(height: 10),
                  Text(
                    '${(rate * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1B2340),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${correct}/${answered} 题',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF8A93A8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _OverviewItem {
  const _OverviewItem(this.icon, this.value, this.label, this.color);

  final IconData icon;
  final String value;
  final String label;
  final Color color;
}

class _FrequencyItem {
  const _FrequencyItem(this.frequency, this.label, this.color);

  final Frequency frequency;
  final String label;
  final Color color;
}
