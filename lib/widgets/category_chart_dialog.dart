import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/duration_formatter.dart';

class CategoryChartDialog extends StatelessWidget {
  const CategoryChartDialog({
    super.key,
    required this.tasks,
    required this.title,
  });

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

    final totalMinutes = totals.values.fold<int>(0, (sum, m) => sum + m);
    final sortedEntries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (totalMinutes == 0)
              const Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('No data to display'),
              )
            else ...[
              SizedBox(
                height: 200,
                child: Stack(
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 60,
                        startDegreeOffset: -90,
                        sections: sortedEntries.map((entry) {
                          return PieChartSectionData(
                            color: _categoryColor(entry.key),
                            value: entry.value.toDouble(),
                            title: '', // Hide titles on segments
                            radius: 25,
                          );
                        }).toList(),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            formatDuration(totalMinutes),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: sortedEntries.length,
                  itemBuilder: (context, index) {
                    final entry = sortedEntries[index];
                    final percentage = (entry.value / totalMinutes) * 100;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _categoryColor(entry.key),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.key[0].toUpperCase() + entry.key.substring(1),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Text(
                            formatDuration(entry.value),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'work':
        return Colors.blue;
      case 'health':
        return Colors.green;
      case 'study':
        return Colors.orange;
      case 'errands':
        return Colors.purple;
      case 'focus':
        return Colors.red;
      case 'personal':
      default:
        return Colors.teal;
    }
  }
}
