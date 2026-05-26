import 'dart:convert';

import 'package:flutter/material.dart';

const kTaskCategories = <String>{
  'work',
  'health',
  'personal',
  'study',
  'errands',
  'focus',
};

class TrackerTask {
  TrackerTask({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.startTime,
    required this.durationMinutes,
    required this.summary,
    required this.iconKey,
    required this.source,
    required this.rawText,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'synced',
    this.goalId,
  });

  final String id;
  final String title;
  final String category;
  final DateTime date;
  final TimeOfDay? startTime;
  final int durationMinutes;
  final String summary;
  final String iconKey;
  final String source;
  final String rawText;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;
  final String? goalId;

  TrackerTask copyWith({
    String? title,
    String? category,
    DateTime? date,
    TimeOfDay? startTime,
    int? durationMinutes,
    String? summary,
    String? iconKey,
    String? source,
    String? rawText,
    DateTime? updatedAt,
    String? syncStatus,
    String? goalId,
  }) {
    return TrackerTask(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      summary: summary ?? this.summary,
      iconKey: iconKey ?? this.iconKey,
      source: source ?? this.source,
      rawText: rawText ?? this.rawText,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      goalId: goalId ?? this.goalId,
    );
  }

  String? validate() {
    if (title.trim().isEmpty) return 'Title cannot be empty';
    if (!kTaskCategories.contains(category)) {
      return 'Category is invalid';
    }
    if (durationMinutes < 5 || durationMinutes > 1440) {
      return 'Duration must be between 5 and 1440 minutes';
    }
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'date': _dateString(date),
      'start_time': startTime == null
          ? null
          : '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}',
      'duration_minutes': durationMinutes,
      'summary': summary,
      'icon_key': iconKey,
      'source': source,
      'raw_text': rawText,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'sync_status': syncStatus,
      'goal_id': goalId,
    };
  }

  static TrackerTask fromMap(Map<dynamic, dynamic> map) {
    return TrackerTask(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'personal',
      date: DateTime.parse(
        (map['date'] as String?) ?? DateTime.now().toIso8601String(),
      ),
      startTime: _parseTime(map['start_time'] as String?),
      durationMinutes: (map['duration_minutes'] as int?) ?? 30,
      summary: (map['summary'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? 'task',
      source: (map['source'] as String?) ?? 'text',
      rawText: (map['raw_text'] as String?) ?? '',
      createdAt: DateTime.parse(
        (map['created_at'] as String?) ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        (map['updated_at'] as String?) ?? DateTime.now().toIso8601String(),
      ),
      syncStatus: (map['sync_status'] as String?) ?? 'synced',
      goalId: map['goal_id'] as String?,
    );
  }

  String toJson() => jsonEncode(toMap());

  static TrackerTask fromJson(String source) =>
      fromMap(jsonDecode(source) as Map<String, dynamic>);

  static TimeOfDay? _parseTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  static String _dateString(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.toIso8601String().split('T').first;
  }
}
