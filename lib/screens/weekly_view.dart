import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../screens/day_timeline_screen.dart';
import '../services/icon_service.dart';
import '../widgets/category_totals.dart';

class WeeklyView extends StatelessWidget {
  const WeeklyView({
    super.key,
    required this.tasks,
    required this.iconService,
    required this.onDelete,
    required this.showSummary,
  });

  final List<TrackerTask> tasks;
  final IconService iconService;
  final Future<void> Function(String id) onDelete;
  final bool showSummary;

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
        CategoryTotals(tasks: weekTasks, title: 'Weekly category totals'),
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
            subtitle: Text('${total}m logged'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DayTimelineScreen(
                  date: date,
                  tasks: tasks,
                  iconService: iconService,
                  onDelete: onDelete,
                  showSummary: showSummary,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
