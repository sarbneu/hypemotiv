/// Main dashboard shell with navigation tabs.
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

  @override
  void initState() {
    super.initState();
    AlarmActiveState.isRinging.addListener(_onRingingChanged);
    _alarmCheckTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      final now = DateTime.now();
      try {
        final alarms = AlarmService().getEnabledAlarms();
        for (final alarm in alarms) {
          if (alarm.scheduledTime.hour == now.hour &&
              alarm.scheduledTime.minute == now.minute) {
            AlarmActiveState.isRinging.value = true;
            if (_currentIndex != 2) {
              setState(() => _currentIndex = 2);
            }
            break;
          }
        }
      } catch (_) {}
    });
  }

  void _onRingingChanged() {
    if (AlarmActiveState.isRinging.value && mounted) {
      if (_currentIndex != 2) {
        setState(() => _currentIndex = 2);
      }
    }
  }

  @override
  void dispose() {
    AlarmActiveState.isRinging.removeListener(_onRingingChanged);
    _alarmCheckTimer?.cancel();
    super.dispose();
  }

  Widget _buildScreen(int index) {
    switch (index) {
      case 0:
        return const ArenaScreen();
      case 1:
        return const SoundLabScreen();
      case 2:
        return const AlarmActiveScreen();
      case 3:
        return const SleepMatrixScreen();
      case 4:
        return const MoreScreen();
      default:
        return const ArenaScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CyberTheme.bg,
      body: _buildScreen(_currentIndex),
      bottomNavigationBar: BottomNavigationBar(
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
            icon: Icon(Icons.task_alt),
            label: 'MISSIONS',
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
  }
}
