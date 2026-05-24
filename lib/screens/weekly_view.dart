import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../services/icon_service.dart';
import '../widgets/category_totals.dart';
import '../widgets/task_card.dart';

class WeeklyView extends StatelessWidget {
  const WeeklyView({
    super.key,
    required this.tasks,
    required this.iconService,
    required this.onDelete,
  });

  final List<TrackerTask> tasks;
  final IconService iconService;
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

    final grouped = <String, List<TrackerTask>>{};
    for (final task in weekTasks) {
      final key = DateFormat('EEE, MMM d').format(task.date);
      grouped.putIfAbsent(key, () => []).add(task);
    }

    return ListView(
      children: [
        CategoryTotals(tasks: weekTasks, title: 'Weekly category totals'),
        if (grouped.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No tasks this week'),
          )
        else
          ...grouped.entries.map((entry) {
            return ExpansionTile(
              title: Text(entry.key),
              children: entry.value
                  .map(
                    (task) => TaskCard(
                      task: task,
                      iconService: iconService,
                      onDelete: () => onDelete(task.id),
                    ),
                  )
                  .toList(),
            );
          }),
      ],
    );
  }
}
