/// Streak service - tracks consecutive active days.
library;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hypemotiv/models/streak.dart';

class StreakService {
  static const String boxName = 'streaks';
  late Box<Streak> _box;
  Streak? _cached;

  StreakService() {
    _box = Hive.box<Streak>(boxName);
  }

  String _currentUserId() => 'default_user';

  /// Initialize the streak for the current user. Call once at app start.
  Future<void> init() async {
    if (_cached != null) return;
    final userId = _currentUserId();
    final existing = _box.get(userId);
    if (existing != null) {
      _cached = existing;
    } else {
      final newStreak = Streak(userId: userId);
      await _box.put(userId, newStreak);
      _cached = newStreak;
    }
  }

  /// Get or create the streak for the current user.
  Streak getOrInitStreak() {
    if (_cached != null) return _cached!;
    final userId = _currentUserId();
    final existing = _box.get(userId);
    if (existing != null) {
      _cached = existing;
      return existing;
    }
    final newStreak = Streak(userId: userId);
    _box.put(userId, newStreak);
    _cached = newStreak;
    return newStreak;
  }

  /// Update streak for the current day (called at app open).
  Future<Streak> updateStreak() async {
    await init();
    final streak = _cached!;
    final today = DateTime.now();

    // Check if we need to increment the streak
    if (streak.lastActive == null) {
      // First time ever
      final updated = streak.copyWith(
        currentStreak: 1,
        longestStreak: 1,
        lastActive: today,
      );
      _box.put(streak.userId, updated);
      _cached = updated;
      return updated;
    }

    final daysSinceLast = today.difference(streak.lastActive!).inDays;

    Streak updatedStreak;
    if (daysSinceLast == 1) {
      // Consecutive day
      updatedStreak = streak.copyWith(
        currentStreak: streak.currentStreak + 1,
        longestStreak: streak.currentStreak + 1 > streak.longestStreak
            ? streak.currentStreak + 1
            : streak.longestStreak,
        lastActive: today,
      );
    } else if (daysSinceLast > 1) {
      // Streak broken
      updatedStreak = streak.copyWith(
        currentStreak: 1,
        lastActive: today,
      );
    } else {
      // Same day, just update
      updatedStreak = streak.copyWith(lastActive: today);
    }

    await _box.put(streak.userId, updatedStreak);
    _cached = updatedStreak;
    return updatedStreak;
  }

  /// Get the current streak count.
  int get currentStreak => _cached?.currentStreak ?? getOrInitStreak().currentStreak;

  /// Get the longest streak.
  int get longestStreak => _cached?.longestStreak ?? getOrInitStreak().longestStreak;
}
