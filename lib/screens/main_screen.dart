/// Main dashboard shell with eight navigation tabs.
///
/// Screens are built lazily — only the active tab is constructed. This
/// prevents a single screen's service initialization (e.g. Hive box access)
/// from crashing the entire app at startup.
library;

import 'package:flutter/material.dart';
import 'package:hypemotiv/screens/alarm_active_screen.dart';
import 'package:hypemotiv/screens/alarm_screen.dart';
import 'package:hypemotiv/screens/arena_screen.dart';
import 'package:hypemotiv/screens/sleep_matrix_screen.dart';
import 'package:hypemotiv/screens/sleep_screen.dart';
import 'package:hypemotiv/screens/sleep_tracking_screen.dart';
import 'package:hypemotiv/screens/more_screen.dart';
import 'package:hypemotiv/screens/sound_lab_screen.dart';
import 'package:hypemotiv/widgets/cyber_theme.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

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
        return const SleepTrackingScreen();
      case 5:
        return const AlarmScreen();
      case 6:
        return const SleepScreen();
      case 7:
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
            icon: Icon(Icons.bar_chart),
            label: 'STATS',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bedtime_outlined),
            label: 'SLEEP',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_alarm),
            label: 'ALARM',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'SLEEP ANLY',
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
