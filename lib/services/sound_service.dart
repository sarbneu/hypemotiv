library;

import 'dart:convert';
import 'package:http/http.dart' as http;

class Sound {
  final String id;
  final String name;
  final String url;
  final String category;
  final String imageUrl;
  final DateTime? createdAt;

  Sound({
    required this.id,
    required this.name,
    required this.url,
    required this.category,
    required this.imageUrl,
    this.createdAt,
  });

  factory Sound.fromJson(Map<String, dynamic> json) {
    return Sound(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown Sound',
      url: json['url'] ?? '',
      category: json['category'] ?? 'General',
      imageUrl: json['imageUrl'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'category': category,
      'imageUrl': imageUrl,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}

class SoundService {
  static const String _apiBase = 'https://myinstants.com';
  final Map<String, List<Sound>> _cachedSounds = {};

  Future<List<Sound>> fetchSounds({String category = 'all', int limit = 50}) async {
    if (_cachedSounds.containsKey(category) && _cachedSounds[category]!.length >= limit) {
      return _cachedSounds[category]!;
    }

    try {
      final response = await http.get(
        Uri.parse('$_apiBase/search/?q=&limit=$limit&format=json'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final sounds = <Sound>[];

        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final sound = Sound(
              id: item['_id'] ?? item['id'] ?? '',
              name: item['name'] ?? item['title'] ?? 'Unknown',
              url: item['url'] ?? '',
              category: item['category'] ?? 'General',
              imageUrl: item['imageUrl'] ?? item['logo'] ?? '',
              createdAt: item['createdAt'] != null
                  ? DateTime.parse(item['createdAt'].toString())
                  : DateTime.now(),
            );
            sounds.add(sound);
          }
        }

        if (category != 'all' || sounds.isNotEmpty) {
          _cachedSounds['all'] = sounds;
        }

        return sounds.take(limit).toList();
      } else {
        return _getDemoSounds();
      }
    } catch (e) {
      return _getDemoSounds();
    }
  }

  List<Sound> _getDemoSounds() {
    const String base = 'https://www.myinstants.com/media/sounds/';
    return [
      Sound(id: 'local_bruh', name: 'Bruh (Local Asset)', url: 'audio/bruh.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_airhorn', name: 'Airhorn (Local Asset)', url: 'audio/airhorn.mp3', category: 'Alarm', imageUrl: ''),
      Sound(id: 'local_oof', name: 'Roblox OOF (Local Asset)', url: 'audio/roblox_oof.mp3', category: 'Game', imageUrl: ''),
      Sound(id: 'local_damage', name: 'Emotional Damage (Local Asset)', url: 'audio/emotional_damage.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_fbi', name: 'FBI Open Up (Local Asset)', url: 'audio/fbi_open_up.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_vine', name: 'Vine Boom (Local Asset)', url: 'audio/vine_boom.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_pipe', name: 'Metal Pipe (Local Asset)', url: 'audio/metal_pipe.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_bell', name: 'Morning Bell (Local Asset)', url: 'audio/bell.mp3', category: 'Alarm', imageUrl: ''),
      Sound(id: 'local_violin', name: 'Sad Violin (Local Asset)', url: 'audio/sad_violin.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_discord', name: 'Discord (Local Asset)', url: 'audio/discord.mp3', category: 'General', imageUrl: ''),
      Sound(id: 'local_yeet', name: 'Yeet (Local Asset)', url: 'audio/yeet.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'local_quack', name: 'Duck Quack (Local Asset)', url: 'audio/quack.mp3', category: 'General', imageUrl: ''),
      Sound(id: 'offline_winxp', name: 'Windows XP Startup', url: '${base}windows-xp-startup.mp3', category: 'General', imageUrl: ''),
      Sound(id: 'offline_mission', name: 'Mission Impossible', url: '${base}mission-impossible.mp3', category: 'Game', imageUrl: ''),
      Sound(id: 'offline_mario', name: 'Mario Jump', url: '${base}mario-jump.mp3', category: 'Mario', imageUrl: ''),
      Sound(id: 'offline_mario_coin', name: 'Mario Coin', url: '${base}mario-coin.mp3', category: 'Mario', imageUrl: ''),
      Sound(id: 'offline_mgs', name: 'Metal Gear Alert', url: '${base}metal-gear-solid-alert.mp3', category: 'Game', imageUrl: ''),
      Sound(id: 'offline_illuminati', name: 'Illuminati Theme', url: '${base}illuminati.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_fart', name: 'Wet Fart', url: '${base}wet-fart.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_damnson', name: 'Damn Son', url: '${base}damn-son.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_ahshit', name: 'Ah Shit Here We Go Again', url: '${base}ah-shit-here-we-go-again.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_trombone', name: 'Sad Trombone', url: '${base}sad-trombone.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_tbc', name: 'To Be Continued', url: '${base}to-be-continued.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_hello', name: 'Hello There', url: '${base}hello-there.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_rickroll', name: 'Never Gonna Give You Up', url: '${base}never-gonna-give-you-up.mp3', category: 'Meme', imageUrl: ''),
      Sound(id: 'offline_alarmclock', name: 'Classic Alarm', url: '${base}alarm-clock.mp3', category: 'Alarm', imageUrl: ''),
      Sound(id: 'offline_siren', name: 'Air Raid Siren', url: '${base}siren.mp3', category: 'Alarm', imageUrl: ''),
      Sound(id: 'offline_punch', name: 'Punch Sound', url: '${base}punch.mp3', category: 'Game', imageUrl: ''),
      Sound(id: 'offline_gunshot', name: 'Gunshot', url: '${base}gunshot.mp3', category: 'Game', imageUrl: ''),
    ];
  }

  List<String> getCategories() {
    return [
      'Alarm',
      'Game',
      'Meme',
      'Siri',
      'Mario',
      'General',
      'All',
    ];
  }

  Sound? getSoundById(String id, List<Sound> sounds) {
    return sounds.firstWhere(
      (s) => s.id == id,
      orElse: () => Sound(
        id: id,
        name: 'Unknown Sound',
        url: '',
        category: 'General',
        imageUrl: '',
      ),
    );
  }

  void clearCache() {
    _cachedSounds.clear();
  }
}

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();
  factory SoundManager() => _instance;

  SoundManager._internal();

  final SoundService _soundService = SoundService();

  Future<List<Sound>> fetchSounds({String category = 'all', int limit = 50}) async {
    return _soundService.fetchSounds(category: category, limit: limit);
  }

  List<String> getCategories() => _soundService.getCategories();

  Sound? getSoundById(String id, List<Sound> sounds) {
    return _soundService.getSoundById(id, sounds);
  }
}
