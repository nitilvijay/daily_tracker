import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/icon_service.dart';
import '../widgets/task_card.dart';

class DailyView extends StatelessWidget {
  const DailyView({
    super.key,
    required this.tasks,
    required this.iconService,
    required this.onDelete,
    required this.date,
    required this.showSummary,
  });

  final List<TrackerTask> tasks;
  final IconService iconService;
  final Future<void> Function(String id) onDelete;
  final DateTime date;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    final dayTasks = tasks
        .where(
          (t) =>
              t.date.year == date.year &&
              t.date.month == date.month &&
              t.date.day == date.day,
        )
        .toList();
    if (dayTasks.isEmpty) {
      return const Center(child: Text('No tasks for this day'));
    }
    return ListView.builder(
      itemCount: dayTasks.length,
      itemBuilder: (context, index) {
        final task = dayTasks[index];
        return TaskCard(
          task: task,
          iconService: iconService,
          onDelete: () => onDelete(task.id),
          showSummary: showSummary,
        );
      },
    );
  }
}
