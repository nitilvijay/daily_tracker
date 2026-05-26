import 'package:uuid/uuid.dart';

class DailyGoal {
  DailyGoal({
    String? id,
    required this.title,
    required this.targetMinutes,
    required this.date,
    this.category,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String title;
  final int targetMinutes;
  final DateTime date;
  final String? category;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'target_minutes': targetMinutes,
    'date': DateTime(date.year, date.month, date.day).toIso8601String(),
    'category': category,
  };

  static DailyGoal fromMap(Map<dynamic, dynamic> map) {
    return DailyGoal(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? '',
      targetMinutes: (map['target_minutes'] as int?) ?? 60,
      date: DateTime.parse(
        (map['date'] as String?) ?? DateTime.now().toIso8601String(),
      ),
      category: map['category'] as String?,
    );
  }
}
