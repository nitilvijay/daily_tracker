import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/icon_service.dart';
import '../widgets/category_totals.dart';

class MonthlyView extends StatelessWidget {
  const MonthlyView({
    super.key,
    required this.tasks,
    required this.iconService,
  });

  final List<TrackerTask> tasks;
  final IconService iconService;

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
        CategoryTotals(tasks: monthTasks, title: 'Monthly category totals'),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(daysInMonth, (index) {
              final day = index + 1;
              final total = byDay[day] ?? 0;
              return Container(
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
                    Text('${total}m', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
