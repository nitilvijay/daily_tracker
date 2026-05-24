import 'package:daily_tracker_2/models/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('task validates allowed category and duration', () {
    final task = TrackerTask(
      id: '1',
      title: 'Study math',
      category: 'study',
      date: DateTime(2026, 5, 24),
      startTime: const TimeOfDay(hour: 8, minute: 0),
      durationMinutes: 60,
      summary: 'Test',
      iconKey: 'study_book',
      source: 'text',
      rawText: 'study',
      createdAt: DateTime(2026, 5, 24),
      updatedAt: DateTime(2026, 5, 24),
    );

    expect(task.validate(), isNull);
  });
}
