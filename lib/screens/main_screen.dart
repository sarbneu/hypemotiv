/// Main dashboard shell with navigation tabs.
///
/// Missions page (AlarmActiveScreen) is hidden during normal usage.
/// When an alarm rings, the app automatically opens the Missions page and
/// locks navigation (hiding bottom tabs) until the user completes the tasks.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hypemotiv/screens/alarm_active_screen.dart';
import 'package:hypemotiv/screens/arena_screen.dart';
import 'package:hypemotiv/screens/sleep_matrix_screen.dart';
import 'package:hypemotiv/screens/more_screen.dart';
import 'package:hypemotiv/screens/sound_lab_screen.dart';
import 'package:hypemotiv/services/alarm_active_state.dart';
import 'package:hypemotiv/services/alarm_service.dart';
import 'package:hypemotiv/widgets/cyber_theme.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  Timer? _alarmCheckTimer;
  DateTime? _lastTriggeredMinute;

  @override
  void initState() {
    super.initState();
    AlarmActiveState.isRinging.addListener(_onRingingChanged);
    _alarmCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      if (_lastTriggeredMinute != null &&
          _lastTriggeredMinute!.year == now.year &&
          _lastTriggeredMinute!.month == now.month &&
          _lastTriggeredMinute!.day == now.day &&
          _lastTriggeredMinute!.hour == now.hour &&
          _lastTriggeredMinute!.minute == now.minute) {
        return;
      }
      try {
        final alarms = AlarmService().getEnabledAlarms();
        for (final alarm in alarms) {
          if (alarm.scheduledTime.year == now.year &&
              alarm.scheduledTime.month == now.month &&
              alarm.scheduledTime.day == now.day &&
              alarm.scheduledTime.hour == now.hour &&
              alarm.scheduledTime.minute == now.minute) {
            _lastTriggeredMinute = now;
            AlarmActiveState.isRinging.value = true;
            break;
          }
        }
      } catch (_) {}
    });
  }

  void _onRingingChanged() {
    if (!mounted) return;
    setState(() {
      if (!AlarmActiveState.isRinging.value) {
        _currentIndex = 0; // Return to ALARMS tab when disarmed
      }
    });
  }

  @override
  void dispose() {
    AlarmActiveState.isRinging.removeListener(_onRingingChanged);
    _alarmCheckTimer?.cancel();
    super.dispose();
  }

  Widget _buildScreen(int index) {
    if (AlarmActiveState.isRinging.value) {
      return const AlarmActiveScreen();
    }
    switch (index) {
      case 0:
        return const ArenaScreen();
      case 1:
        return const SoundLabScreen();
      case 2:
        return const SleepMatrixScreen();
      case 3:
        return const MoreScreen();
      default:
        return const ArenaScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AlarmActiveState.isRinging,
      builder: (BuildContext context, bool isRinging, Widget? child) {
        return Scaffold(
          backgroundColor: CyberTheme.bg,
          body: _buildScreen(_currentIndex),
          bottomNavigationBar: isRinging
              ? const SizedBox.shrink() // Completely hide navigation and lock app when alarm rings
              : BottomNavigationBar(
                  currentIndex: _currentIndex,
                  onTap: (index) => setState(() => _currentIndex = index),
                  backgroundColor: CyberTheme.panel,
                  selectedItemColor: CyberTheme.lime,
                  unselectedItemColor: CyberTheme.muted,
                  selectedLabelStyle: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    letterSpacing: 1.4,
                  ),
                  type: BottomNavigationBarType.fixed,
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.alarm),
                      label: 'ALARMS',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.graphic_eq),
                      label: 'BOUND LAB',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.bedtime_outlined),
                      label: 'SLEEP',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.more_horiz),
                      label: 'MORE',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
