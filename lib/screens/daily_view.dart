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
  });

  final List<TrackerTask> tasks;
  final IconService iconService;
  final Future<void> Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = tasks
        .where(
          (t) =>
              t.date.year == now.year &&
              t.date.month == now.month &&
              t.date.day == now.day,
        )
        .toList();
    if (today.isEmpty) return const Center(child: Text('No tasks for today'));

    return ListView.builder(
      itemCount: today.length,
      itemBuilder: (context, index) {
        final task = today[index];
        return TaskCard(
          task: task,
          iconService: iconService,
          onDelete: () => onDelete(task.id),
        );
      },
    );
  }
}
