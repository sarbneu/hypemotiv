/// Audio playback for alarm sounds, ripped clips and voice messages.
///
/// Multi-platform audio service with direct byte streaming, local asset fallback,
/// and reliable web/native media handling.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:hypemotiv/services/hype_api.dart';
import 'package:http/http.dart' as http;

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  /// Bundled sound asset path for audioplayers.
  static const String localTestAsset = 'audio/test_alarm.wav';

  /// Verified reachable meme sound.
  static const String fallbackSoundUrl =
      'https://www.myinstants.com/media/sounds/bruh-sound-effect_WstdzdM.mp3';

  static const Duration _fetchTimeout = Duration(seconds: 10);

  AudioPlayer? _audioPlayer;

  Future<void> init() async {
    _audioPlayer ??= AudioPlayer();
    try {
      await _audioPlayer!.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const <AVAudioSessionOptions>{},
          ),
        ),
      );
      await _audioPlayer!.setVolume(1.0);
    } catch (_) {
      // Audio context configuration is unsupported on some platforms.
    }
  }

  AudioPlayer get _player {
    _audioPlayer ??= AudioPlayer();
    return _audioPlayer!;
  }

  /// Play the bundled test alarm sound directly from local assets.
  Future<void> playLocalTest({bool loop = false}) async {
    try {
      await _player.stop();
      await _player.setReleaseMode(
        loop ? ReleaseMode.loop : ReleaseMode.release,
      );
      await _player.setVolume(1.0);
      await _player.play(AssetSource(localTestAsset));
    } catch (e) {
      debugPrint('AudioService: local test sound failed ($e); using fallback URL');
      await play(fallbackSoundUrl, loop: loop);
    }
  }

  /// Play a local file path, asset, or remote HTTP(S) URL.
  Future<void> play(String audioUrl, {bool loop = false}) async {
    final String source =
        audioUrl.trim().isEmpty ? fallbackSoundUrl : audioUrl.trim();
    try {
      if (kIsWeb && HypeApi.isUnsupportedAudioScheme(source)) {
        throw StateError('Unsupported audio scheme in "$source" on web');
      }

      await _player.stop();
      await _player.setReleaseMode(
        loop ? ReleaseMode.loop : ReleaseMode.release,
      );
      await _player.setVolume(1.0);

      if (source.startsWith('/') || source.startsWith('file://')) {
        // Local device file path
        final String cleanPath = source.replaceFirst(RegExp(r'^file://'), '');
        await _player.play(DeviceFileSource(cleanPath));
      } else if (source.startsWith('assets/') || source.startsWith('audio/')) {
        // Bundled asset path
        final String cleanAsset = source.replaceFirst(RegExp(r'^assets/'), '');
        await _player.play(AssetSource(cleanAsset));
      } else {
        // Remote HTTP/HTTPS URL (e.g. MyInstants MP3)
        bool playedSuccessfully = false;

        // Step 1: Fetch audio bytes directly with user-agent headers.
        // This solves cross-origin, user-agent, and redirect issues across Android/iOS/Web/macOS.
        try {
          final String targetUrl = kIsWeb ? HypeApi.playableUrl(source) : source;
          final response = await http
              .get(
                Uri.parse(targetUrl),
                headers: const {
                  'User-Agent':
                      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                  'Accept': 'audio/mpeg,audio/*;q=0.9,*/*;q=0.8',
                },
              )
              .timeout(_fetchTimeout);

          if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
            await _player.play(BytesSource(response.bodyBytes));
            playedSuccessfully = true;
          }
        } catch (byteErr) {
          debugPrint('AudioService: byte download failed for $source ($byteErr)');
        }

        // Step 2: If direct byte streaming failed, attempt native URL streaming
        if (!playedSuccessfully) {
          try {
            await _player.play(UrlSource(source));
            playedSuccessfully = true;
          } catch (urlErr) {
            debugPrint('AudioService: UrlSource failed for $source ($urlErr)');
          }
        }

        // Step 3: If both byte fetch and UrlSource failed, throw to trigger asset fallback
        if (!playedSuccessfully) {
          throw StateError('Failed to play remote URL "$source"');
        }
      }
    } catch (e) {
      debugPrint('AudioService: play failed for $source ($e); playing local asset fallback');
      await _playFallback(loop: loop);
    }
  }

  /// Guaranteed offline local asset fallback (requires no network connection).
  Future<void> _playFallback({bool loop = false}) async {
    try {
      await _player.stop();
      await _player.setReleaseMode(
        loop ? ReleaseMode.loop : ReleaseMode.release,
      );
      await _player.setVolume(1.0);
      await _player.play(AssetSource(localTestAsset));
    } catch (e) {
      debugPrint('AudioService: local asset fallback also failed: $e');
    }
  }

  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.resume();
  Future<void> stop() => _player.stop();
  Future<Duration?> getDuration() => _player.getDuration();

  bool get isPlaying => _player.state == PlayerState.playing;
  PlayerState get state => _player.state;

  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await pause();
    } else {
      await resume();
    }
  }

  Future<void> dispose() => _player.dispose();
}
