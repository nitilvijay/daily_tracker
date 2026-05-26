import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../services/icon_service.dart';
import '../widgets/task_card.dart';

class DayTimelineScreen extends StatelessWidget {
  const DayTimelineScreen({
    super.key,
    required this.date,
    required this.tasks,
    required this.iconService,
    required this.onDelete,
    required this.showSummary,
  });

  final DateTime date;
  final List<TrackerTask> tasks;
  final IconService iconService;
  final Future<void> Function(String id) onDelete;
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
    return Scaffold(
      appBar: AppBar(title: Text(DateFormat('EEE, MMM d').format(date))),
      body: dayTasks.isEmpty
          ? const Center(child: Text('No tasks for this day'))
          : ListView.builder(
              itemCount: dayTasks.length,
              itemBuilder: (context, index) => TaskCard(
                task: dayTasks[index],
                iconService: iconService,
                onDelete: () => onDelete(dayTasks[index].id),
                showSummary: showSummary,
              ),
            ),
    );
  }
}
