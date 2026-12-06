/// Oracle configuration constants.
///
/// Automatically maps `localhost` to `10.0.2.2` when running on Android emulators
/// so the app can reach the Node backend running on the host machine.
library;

import 'package:flutter/foundation.dart';

class OracleConfig {
  // Database connection details
  static const String oracleUser = 'your_username';
  static const String oraclePassword = 'your_password';
  static const String oracleHost = 'localhost';
  static const String oraclePort = '1521';
  static const String oracleService = 'ORCL';
  static const String oracleConnectString = 'localhost:1521/ORCL';

  // REST API endpoints for the mobile app to sync with Oracle.
  static String get apiBaseUrl {
    const configured = String.fromEnvironment('HYPE_API_URL');
    final raw = configured.isNotEmpty ? configured : 'http://localhost:3000/api';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return raw
          .replaceAll('://localhost:', '://10.0.2.2:')
          .replaceAll('://127.0.0.1:', '://10.0.2.2:');
    }
    return raw;
  }
  static String get alarmsEndpoint => '$apiBaseUrl/alarms';
  static String get checklistsEndpoint => '$apiBaseUrl/checklists';
  static String get streaksEndpoint => '$apiBaseUrl/streaks';
  static String get quotesEndpoint => '$apiBaseUrl/quotes';

  // Extended endpoints (scraping, Oracle BLOB files, video rip, Node email)
  static String get soundsEndpoint => '$apiBaseUrl/sounds';
  static String get filesEndpoint => '$apiBaseUrl/files';
  static String get ripEndpoint => '$apiBaseUrl/rip';
  static String get emailEndpoint => '$apiBaseUrl/email/send';

  // App metadata
  static const String appName = 'HypeMotiv';
  static const String studentId = '2527665';
  static const String college = 'Patan College for Professional Studies';
  static const String affiliation = 'University of Bedfordshire';

  // Suggested demo alarm schedules for the alarm screen
  static const List<Map<String, dynamic>> suggestedAlarms = [
    {
      'title': 'Morning Wake Up',
      'time': '07:00 AM',
      'audioUrl': 'https://www.myinstants.com/media/sounds/bell.mp3',
      'notes': 'Gentle bell alarm for morning'
    },
    {
      'title': 'Midday Reminder',
      'time': '12:00 PM',
      'audioUrl': 'https://www.myinstants.com/media/sounds/airhorn.mp3',
      'notes': 'Lunch break reminder'
    },
    {
      'title': 'Evening Wind Down',
      'time': '09:00 PM',
      'audioUrl': 'https://www.myinstants.com/media/sounds/bruh-sound-effect_WstdzdM.mp3',
      'notes': 'End of day relaxation alarm'
    }
  ];
}
