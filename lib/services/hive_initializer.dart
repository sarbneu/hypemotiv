library;

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hypemotiv/models/task.dart';
import 'package:hypemotiv/models/alarm.dart';
import 'package:hypemotiv/models/streak.dart';
import 'package:hypemotiv/models/sleep_session.dart';
import 'package:hypemotiv/services/task_adapter.dart';
import 'package:hypemotiv/services/alarm_adapter.dart';
import 'package:hypemotiv/services/streak_adapter.dart';
import 'package:hypemotiv/services/sleep_session_adapter.dart';

class HiveInitializer {
  static Future<void> init() async {
    try {
      await Hive.initFlutter();

      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(TaskAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(AlarmAdapter());
      }
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(StreakAdapter());
      }
      if (!Hive.isAdapterRegistered(3)) {
        Hive.registerAdapter(SleepSessionAdapter());
      }

      if (!Hive.isBoxOpen('checklist')) {
        await Hive.openBox<Task>('checklist');
      }
      if (!Hive.isBoxOpen('alarms')) {
        await Hive.openBox<Alarm>('alarms');
      }
      if (!Hive.isBoxOpen('streaks')) {
        await Hive.openBox<Streak>('streaks');
      }
      if (!Hive.isBoxOpen('sleep_sessions')) {
        await Hive.openBox<SleepSession>('sleep_sessions');
      }
    } catch (e) {
      debugPrint('HiveInitializer error: $e');
    }
  }
}
