import 'package:hive_flutter/hive_flutter.dart';

import '../models/task.dart';

class StorageService {
  static const _tasksBox = 'tasks';
  static const _queueBox = 'pending_queue';
  static const _goalsBox = 'goals';

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(_tasksBox);
    await Hive.openBox<Map>(_queueBox);
    await Hive.openBox<Map>(_goalsBox);
  }

  Box<Map> get _tasks => Hive.box<Map>(_tasksBox);
  Box<Map> get _queue => Hive.box<Map>(_queueBox);
  Box<Map> get _goals => Hive.box<Map>(_goalsBox);

  Future<void> putTask(TrackerTask task) async {
    await _tasks.put(task.id, task.toMap());
  }

  Future<void> deleteTask(String id) async {
    await _tasks.delete(id);
  }

  List<TrackerTask> allTasks() {
    return _tasks.values.map((value) => TrackerTask.fromMap(value)).toList()
      ..sort((a, b) {
        final dateCmp = a.date.compareTo(b.date);
        if (dateCmp != 0) return dateCmp;
        final aMinutes =
            (a.startTime?.hour ?? 0) * 60 + (a.startTime?.minute ?? 0);
        final bMinutes =
            (b.startTime?.hour ?? 0) * 60 + (b.startTime?.minute ?? 0);
        return aMinutes.compareTo(bMinutes);
      });
  }

  Future<void> enqueueRawText({
    required String id,
    required String text,
    required String source,
    String? taskId,
  }) async {
    await _queue.put(id, {
      'id': id,
      'text': text,
      'source': source,
      'task_id': taskId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  List<Map<dynamic, dynamic>> pendingQueue() => _queue.values.toList();

  Future<void> dequeue(String id) async {
    await _queue.delete(id);
  }

  Future<void> putGoal(Map<String, dynamic> goalMap) async {
    await _goals.put(goalMap['id'] as String, goalMap);
  }

  List<Map<dynamic, dynamic>> allGoals() => _goals.values.toList();
}
