import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../screens/day_timeline_screen.dart';
import '../services/duration_formatter.dart';
import '../services/icon_service.dart';
import '../widgets/category_chart_dialog.dart';

class WeeklyView extends StatelessWidget {
  const WeeklyView({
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
    final start = now.subtract(Duration(days: now.weekday - 1));
    final weekTasks = tasks.where((t) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      final end = start.add(const Duration(days: 7));
      return !day.isBefore(DateTime(start.year, start.month, start.day)) &&
          day.isBefore(end);
    }).toList();

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (context) => CategoryChartDialog(
                tasks: weekTasks,
                title: 'Weekly Category Totals',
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
        ...List.generate(7, (index) {
          final date = DateTime(start.year, start.month, start.day + index);
          final total = weekTasks
              .where(
                (t) =>
                    t.date.year == date.year &&
                    t.date.month == date.month &&
                    t.date.day == date.day,
              )
              .fold<int>(0, (sum, t) => sum + t.durationMinutes);
          return ListTile(
            title: Text(DateFormat('EEE, MMM d').format(date)),
            subtitle: Text('${formatDuration(total)} logged'),
            trailing: const Icon(Icons.chevron_right),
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
          );
        }),
      ],
    );
  }
}
