import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../services/icon_service.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.iconService,
    this.onDelete,
    this.showSummary = true,
  });

  final TrackerTask task;
  final IconService iconService;
  final VoidCallback? onDelete;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    final start = task.startTime == null
        ? '--:--'
        : '${task.startTime!.hour.toString().padLeft(2, '0')}:${task.startTime!.minute.toString().padLeft(2, '0')}';
    final subtitle = showSummary
        ? '${task.summary}\n$start • ${task.durationMinutes}m • ${DateFormat('EEE, MMM d').format(task.date)}'
        : '$start • ${task.durationMinutes}m • ${DateFormat('EEE, MMM d').format(task.date)}';
    return Card(
      child: ListTile(
        leading: Icon(iconService.iconFor(task.iconKey)),
        title: Text(task.title),
        subtitle: Text(subtitle),
        isThreeLine: showSummary,
        trailing: onDelete == null
            ? null
            : IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
      ),
    );
  }
}
