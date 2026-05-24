import 'package:flutter/material.dart';

import '../models/task.dart';

class CategoryTotals extends StatelessWidget {
  const CategoryTotals({super.key, required this.tasks, required this.title});

  final List<TrackerTask> tasks;
  final String title;

  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    for (final task in tasks) {
      totals.update(
        task.category,
        (value) => value + task.durationMinutes,
        ifAbsent: () => task.durationMinutes,
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (totals.isEmpty)
              const Text('No totals yet')
            else
              ...totals.entries.map((entry) {
                final h = entry.value ~/ 60;
                final m = entry.value % 60;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${entry.key} - ${h}h ${m}m'),
                );
              }),
          ],
        ),
      ),
    );
  }
}
