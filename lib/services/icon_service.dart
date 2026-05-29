import 'package:flutter/material.dart';

class IconService {
  static const _iconMap = <String, IconData>{
    // Category defaults
    'work_laptop': Icons.laptop,
    'health_run': Icons.directions_run,
    'personal_home': Icons.home,
    'study_book': Icons.menu_book,
    'errands_cart': Icons.shopping_cart,
    'focus_timer': Icons.timer,

    // Common alternates/specifics
    'work': Icons.work,
    'meeting': Icons.groups,
    'email': Icons.email,
    'coding': Icons.code,
    'gym': Icons.fitness_center,
    'walking': Icons.directions_walk,
    'bike': Icons.directions_bike,
    'food': Icons.restaurant,
    'shopping': Icons.shopping_bag,
    'grocery': Icons.local_grocery_store,
    'meditation': Icons.self_improvement,
    'reading': Icons.auto_stories,
    'cleaning': Icons.cleaning_services,
    'money': Icons.payments,
    'travel': Icons.flight,
    'game': Icons.sports_esports,
    'music': Icons.music_note,
    'movie': Icons.movie,
    'internship': Icons.badge,
    'career_building': Icons.trending_up,
    'project': Icons.account_tree,
    'task': Icons.task_alt,
  };

  IconData iconFor(String iconKey) {
    // Try exact match
    if (_iconMap.containsKey(iconKey)) {
      return _iconMap[iconKey]!;
    }
    // Try simple fuzzy match (e.g. "laptop" matches "work_laptop")
    for (final entry in _iconMap.entries) {
      if (entry.key.contains(iconKey) || iconKey.contains(entry.key)) {
        return entry.value;
      }
    }
    return Icons.task_alt;
  }

  List<String> get availableKeys => _iconMap.keys.toList();

  String defaultIconForCategory(String category) {
    final lower = category.toLowerCase();
    switch (lower) {
      case 'work':
        return 'work_laptop';
      case 'health':
        return 'health_run';
      case 'study':
        return 'study_book';
      case 'errands':
        return 'errands_cart';
      case 'focus':
        return 'focus_timer';
      case 'personal':
        return 'personal_home';
      default:
        if (lower.contains('intern')) return 'internship';
        if (lower.contains('career')) return 'career_building';
        if (lower.contains('project')) return 'project';
        return 'task';
    }
  }
}
