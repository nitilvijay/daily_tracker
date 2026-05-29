import 'package:flutter/material.dart';

import '../models/task.dart';
import '../screens/day_timeline_screen.dart';
import '../services/duration_formatter.dart';
import '../services/icon_service.dart';
import '../widgets/category_chart_dialog.dart';

class MonthlyView extends StatelessWidget {
  const MonthlyView({
    super.key,
    required this.tasks,
    required this.iconService,
    required this.onEdit,
    required this.onDelete,
  });

  final List<TrackerTask> tasks;
  final IconService iconService;
  final Future<void> Function(TrackerTask task) onEdit;
  final Future<void> Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthTasks = tasks
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .toList();
    final byDay = <int, int>{};
    for (final task in monthTasks) {
      byDay.update(
        task.date.day,
        (value) => value + task.durationMinutes,
        ifAbsent: () => task.durationMinutes,
      );
    }

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (context) => CategoryChartDialog(
                tasks: monthTasks,
                title: 'Monthly Category Totals',
              ),
            ),
            icon: const Icon(Icons.donut_large),
            label: const Text('View Category Chart'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(daysInMonth, (index) {
              final day = index + 1;
              final total = byDay[day] ?? 0;
              final date = DateTime(now.year, now.month, day);
              return InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DayTimelineScreen(
                      date: date,
                      tasks: tasks,
                      iconService: iconService,
                      onEdit: onEdit,
                      onDelete: onDelete,
                    ),
                  ),
                ),
                child: Container(
                  width: 64,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: total == 0
                        ? Colors.grey.shade200
                        : Colors.blue.shade100,
                  ),
                  child: Column(
                    children: [
                      Text('$day'),
                      Text(
                        formatDuration(total),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
