import 'package:flutter/material.dart';

class IconService {
  static const _iconMap = <String, IconData>{
    'work_laptop': Icons.laptop,
    'health_run': Icons.directions_run,
    'personal_home': Icons.home,
    'study_book': Icons.menu_book,
    'errands_cart': Icons.shopping_cart,
    'focus_timer': Icons.timer,
    'task': Icons.task_alt,
  };

  IconData iconFor(String iconKey) {
    return _iconMap[iconKey] ?? Icons.task_alt;
  }

  String defaultIconForCategory(String category) {
    switch (category) {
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
      default:
        return 'personal_home';
    }
  }
}
