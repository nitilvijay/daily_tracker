import 'package:flutter/material.dart';

import '../models/goal.dart';

class GoalProgressCard extends StatelessWidget {
  const GoalProgressCard({
    super.key,
    required this.goal,
    required this.currentMinutes,
  });

  final DailyGoal goal;
  final int currentMinutes;

  @override
  Widget build(BuildContext context) {
    final progress = (currentMinutes / goal.targetMinutes).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(goal.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 6),
            Text('${currentMinutes}m / ${goal.targetMinutes}m'),
          ],
        ),
      ),
    );
  }
}
