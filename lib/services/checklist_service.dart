/// Checklist service - manages the 5-task daily checklist.
library;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hypemotiv/models/task.dart';

class ChecklistService {
  static const String boxName = 'checklist';

  Future<Box<Task>> _getTodayBox() async {
    final today = DateTime.now().formatYmd();
    return Hive.openBox<Task>('_day_$today');
  }

  /// Seed the 5 default tasks for the day.
  Future<void> seedDailyChecklist() async {
    final todayBox = await _getTodayBox();
    if (todayBox.isEmpty) {
      final tasks = _getDefaultTasks();
      for (final task in tasks) {
        await todayBox.put(task.id, task);
      }
    }
  }

  Future<void> toggleTask(String taskId) async {
    final todayBox = await _getTodayBox();
    final task = todayBox.get(taskId);
    if (task == null) return;
    final updated = task.copyWith(
      completed: !task.completed,
      completedAt: !task.completed ? DateTime.now() : null,
    );
    await todayBox.put(taskId, updated);
  }

  Future<void> addTask(Task task) async {
    final todayBox = await _getTodayBox();
    await todayBox.put(task.id, task);
  }

  Future<void> deleteTask(String taskId) async {
    final todayBox = await _getTodayBox();
    await todayBox.delete(taskId);
  }

  Future<List<Task>> getTodayTasks() async {
    await seedDailyChecklist();
    final todayBox = await _getTodayBox();
    return todayBox.values.cast<Task>().toList();
  }

  Future<List<Task>> getCompletedTasks() async {
    final todayBox = await _getTodayBox();
    return todayBox.values.where((t) => t.completed).cast<Task>().toList();
  }

  Future<int> getCompletedCount() async {
    final completed = await getCompletedTasks();
    return completed.length;
  }

  Future<void> resetAll() async {
    final todayBox = await _getTodayBox();
    await todayBox.clear();
  }

  List<Task> _getDefaultTasks() {
    return const [
      Task(id: 'walk', title: 'Go for a walk', emoji: '🚶'),
      Task(id: 'read', title: 'Read for 30 minutes', emoji: '📚'),
      Task(id: 'eat', title: 'Have a healthy breakfast', emoji: '🍳'),
      Task(id: 'drink', title: 'Drink 2 liters of water', emoji: '💧'),
      Task(id: 'clean', title: 'Tidy up my space', emoji: '🧹'),
    ];
  }
}

extension DateFormatHelper on DateTime {
  String formatYmd() {
    return '$year${_twoDigits(month)}$_twoDigits(day)';
  }

  String _twoDigits(int n) => n.toString().padLeft(2, '0');
}
