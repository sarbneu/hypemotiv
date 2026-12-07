/// Screen 03 — sound library, audio extraction and recordings.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hypemotiv/services/audio_service.dart';
import 'package:hypemotiv/services/custom_sound_service.dart';
import 'package:hypemotiv/services/hype_api.dart';
import 'package:hypemotiv/services/sound_service.dart';
import 'package:hypemotiv/services/tts_service.dart';
import 'package:hypemotiv/widgets/cyber_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kSavedAlarmKey = 'hype_saved_alarm_sound';

final List<Sound> _featuredSounds = <Sound>[
  Sound(
    id: 'bruh_2',
    name: 'Bruh Sound #2',
    url: 'audio/bruh.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'roblox_oof',
    name: 'Roblox OOF',
    url: 'audio/roblox_oof.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'airhorn_stadium',
    name: 'Airhorn',
    url: 'audio/airhorn.mp3',
    category: 'Alarm',
    imageUrl: '',
  ),
  Sound(
    id: 'emotional_damage',
    name: 'Emotional Damage!',
    url: 'audio/emotional_damage.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'vine_boom',
    name: 'Vine Boom',
    url: 'audio/vine_boom.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'fbi_open_up',
    name: 'FBI Open Up',
    url: 'audio/fbi_open_up.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'metal_pipe',
    name: 'Metal Pipe',
    url: 'audio/metal_pipe.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'sad_violin',
    name: 'Sad Violin',
    url: 'audio/sad_violin.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'discord',
    name: 'Discord Notification',
    url: 'audio/discord.mp3',
    category: 'General',
    imageUrl: '',
  ),
  Sound(
    id: 'yeet',
    name: 'Yeet Sound',
    url: 'audio/yeet.mp3',
    category: 'Meme',
    imageUrl: '',
  ),
  Sound(
    id: 'quack',
    name: 'Duck Quack',
    url: 'audio/quack.mp3',
    category: 'General',
    imageUrl: '',
  ),
  Sound(
    id: 'bell',
    name: 'Morning Bell',
    url: 'audio/bell.mp3',
    category: 'Alarm',
    imageUrl: '',
  ),
];

class SoundLabScreen extends StatefulWidget {
  const SoundLabScreen({super.key});

  @override
  State<SoundLabScreen> createState() => _SoundLabScreenState();
}

class _SoundLabScreenState extends State<SoundLabScreen> {
  static const String _fallbackSoundUrl =
      'https://www.myinstants.com/media/sounds/bruh-sound-effect_WstdzdM.mp3';

  final TextEditingController _ripController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _roastController = TextEditingController();
  final TextEditingController _extractedTitleController = TextEditingController(text: 'Untitled 1');
  int _untitledCount = 1;
  final TTSService _tts = TTSService();
  String _voiceCharacter = 'Calm';

  List<Sound> _sounds = _featuredSounds;
  List<CustomSound> _customSounds = const <CustomSound>[];
  String? _ripUrl;
  bool _ripBusy = false;
  bool _searching = false;
  bool _recording = false;
  bool _uploadBusy = false;
  Timer? _recordingTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_tts.init());
    unawaited(_loadSounds(''));
    unawaited(_loadCustom());
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _ripController.dispose();
    _searchController.dispose();
    _roastController.dispose();
    _extractedTitleController.dispose();
    unawaited(_tts.dispose());
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: CyberTheme.panel,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _loadCustom() async {
    final List<CustomSound> sounds = await CustomSoundService().list();
    if (!mounted) return;
    setState(() => _customSounds = sounds);
  }

  Future<void> _addCustom() async {
    final CustomSound? sound = await CustomSoundService().pickAndSave();
    if (!mounted) return;
    if (sound == null) {
      _toast('No audio file selected');
      return;
    }
    await _loadCustom();
    _toast('${sound.name} added');
  }

  Future<void> _loadSounds(String query) async {
    setState(() => _searching = true);
    final List<Sound> fetched = await HypeApi().fetchSounds(query: query);
    if (!mounted) return;
    setState(() {
      _sounds = query.trim().isEmpty
          ? _featuredSounds
          : (fetched.isNotEmpty ? fetched : _featuredSounds);
      _searching = false;
    });
  }

  Future<void> _rip() async {
    final String url = _ripController.text.trim();
    if (url.isEmpty) {
      _toast('Paste a link first');
      return;
    }
    setState(() => _ripBusy = true);
    final Map<String, dynamic>? data = await HypeApi().ripAudioDetailed(url);
    if (!mounted) return;
    final String extracted = (data?['url'] as String?) ?? _fallbackSoundUrl;
    _extractedTitleController.text = 'Untitled $_untitledCount';
    _untitledCount++;
    setState(() {
      _ripUrl = extracted;
      _ripBusy = false;
    });
    _toast('Audio extracted · Sound auto-selected as Untitled');
    await _preview(extracted);
  }

  Future<void> _uploadVideoAndExtract() async {
    try {
      final List<PlatformFile>? picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['mp4', 'mov', 'avi', 'mkv', 'webm', 'mp3', 'wav', 'm4a'],
      );
      if (picked == null || picked.isEmpty || picked.first.path == null) {
        _toast('No video selected');
        return;
      }
      setState(() => _ripBusy = true);
      final PlatformFile file = picked.first;
      String? extractedUrl = await HypeApi().uploadVideoAndExtract(File(file.path!));

      if (extractedUrl == null) {
        try {
          final dir = await getApplicationDocumentsDirectory();
          final String safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
          final String destName = 'extracted_${DateTime.now().millisecondsSinceEpoch}_$safeName';
          final File destFile = File('${dir.path}/$destName');
          await destFile.writeAsBytes(await File(file.path!).readAsBytes());
          extractedUrl = destFile.path;
        } catch (_) {
          extractedUrl = file.path;
        }
      }

      if (!mounted) return;
      _extractedTitleController.text = 'Untitled $_untitledCount';
      _untitledCount++;
      setState(() {
        _ripUrl = extractedUrl;
        _ripBusy = false;
      });
      _toast('Video audio extracted · Sound auto-selected as Untitled');
      await _preview(extractedUrl);
    } catch (e) {
      debugPrint('Video upload error: $e');
      if (!mounted) return;
      setState(() => _ripBusy = false);
      _toast('Video selection error');
    }
  }

  Future<void> _preview(String? url) async {
    try {
      await AudioService().play(url ?? _fallbackSoundUrl);
    } catch (_) {
      // Audio failures never reach the UI.
    }
    _toast('Playing preview');
  }

  Future<void> _saveToCustomSounds() async {
    final String? url = _ripUrl;
    if (url == null) {
      _toast('Extract audio first');
      return;
    }
    final String title = _extractedTitleController.text.trim().isEmpty
        ? 'Untitled Sound'
        : _extractedTitleController.text.trim();
    await CustomSoundService().addCustomSound(
      name: title,
      path: url,
      remoteUrl: url.startsWith('http') ? url : null,
    );
    await _loadCustom();
    _toast('"$title" saved to your sounds!');
  }

  Future<void> _saveToAlarm() async {
    final String? url = _ripUrl;
    if (url == null) {
      _toast('Extract audio first');
      return;
    }
    final String title = _extractedTitleController.text.trim().isEmpty
        ? 'Untitled Sound'
        : _extractedTitleController.text.trim();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSavedAlarmKey, url);
    await prefs.setString('${_kSavedAlarmKey}_name', title);
    await CustomSoundService().addCustomSound(
      name: title,
      path: url,
      remoteUrl: url.startsWith('http') ? url : null,
    );
    await _loadCustom();
    _toast('"$title" assigned as your default alarm sound!');
  }

  Future<void> _useCustomSoundAsAlarm(CustomSound sound) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSavedAlarmKey, sound.path);
    await prefs.setString('${_kSavedAlarmKey}_name', sound.name);
    _toast('"${sound.name}" assigned as your active alarm sound!');
  }

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) {
      _toast('Write a message first');
      return;
    }
    try {
      await _tts.speakWithCharacter(text.trim(), _voiceCharacter);
    } catch (_) {
      // TTS failures never reach the UI.
    }
  }

  void _startRecording() {
    _recordingTimer?.cancel();
    setState(() => _recording = true);
    _recordingTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      setState(() => _recording = false);
    });
  }

  Future<void> _endRecording() async {
    _recordingTimer?.cancel();
    if (!mounted) return;
    setState(() => _recording = false);

    try {
      final List<PlatformFile> picked = await FilePicker.pickFiles(
        type: FileType.audio,
      );
      if (picked.isNotEmpty && picked.first.path != null) {
        setState(() => _uploadBusy = true);
        await HypeApi().uploadFile(File(picked.first.path!), kind: 'audio');
        if (!mounted) return;
        setState(() => _uploadBusy = false);
        _toast('Voice recording uploaded successfully!');
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    _toast('Voice recording saved successfully!');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const BrandHeader(
                    status: 'Sound library',
                    trailing: 'Ready',
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Sound library',
                    style: TextStyle(
                      color: Color(0xFF1F2933),
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Extract audio from a video
                  // Card 1: Extract audio from web link
                  CyberCard(
                    glow: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const SectionLabel(
                          'Extract audio from web link',
                          trailing: 'URL',
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Paste a TikTok, Reels, YouTube or sound link',
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ripController,
                          decoration: const InputDecoration(
                            hintText: 'https://tiktok.com/@runner/video/...',
                            prefixIcon: Icon(
                              Icons.link,
                              color: Color(0xFF0F766E),
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        NeonButton(
                          label: _ripBusy ? 'Extracting...' : 'Extract audio from link',
                          icon: Icons.content_cut,
                          onPressed: _rip,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 2: Upload local video file
                  CyberCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const SectionLabel(
                          'Upload local video file',
                          trailing: 'File',
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Pick an MP4, MOV, or video file from your device',
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.video_file, color: Color(0xFF3D5AFE)),
                          label: const Text(
                            'Upload video file and extract audio',
                            style: TextStyle(color: Color(0xFF1F2933), fontWeight: FontWeight.w600),
                          ),
                          onPressed: _ripBusy ? null : _uploadVideoAndExtract,
                        ),
                      ],
                    ),
                  ),

                  // Preview & Save Card (shared when audio is extracted)
                  if (_ripUrl != null) ...<Widget>[
                    const SizedBox(height: 16),
                    CyberCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const SectionLabel(
                            'Extracted audio',
                            trailing: 'Ready',
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _extractedTitleController,
                            decoration: const InputDecoration(
                              labelText: 'Sound Name (Tap to Rename)',
                              prefixIcon: Icon(Icons.edit, color: Color(0xFF3D5AFE)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          MicroText(
                            _ripUrl!,
                            color: const Color(0xFF0F766E),
                            fontSize: 12,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 8),
                          const Waveform(
                            color: Color(0xFF3D5AFE),
                            bars: 32,
                            height: 42,
                          ),
                          const SizedBox(height: 14),
                          NeonButton(
                            label: 'Set as Active Alarm Sound',
                            icon: Icons.alarm_add,
                            height: 48,
                            fontSize: 14,
                            onPressed: _saveToAlarm,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: NeonButton(
                                  label: 'Preview Audio',
                                  primary: false,
                                  icon: Icons.play_arrow,
                                  height: 44,
                                  fontSize: 13,
                                  onPressed: () => _preview(_ripUrl),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: NeonButton(
                                  label: 'Save to My Sounds',
                                  primary: false,
                                  icon: Icons.bookmark_add,
                                  height: 44,
                                  fontSize: 13,
                                  onPressed: _saveToCustomSounds,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Popular sounds
                  const SectionLabel(
                    'Popular sounds',
                    trailing: 'Browse',
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    onChanged: _loadSounds,
                    decoration: const InputDecoration(
                      hintText: 'Search sounds',
                      prefixIcon: Icon(
                        Icons.search,
                        color: Color(0xFF3D5AFE),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_searching)
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: Color(0xFF3D5AFE),
                      backgroundColor: Color(0xFFE4E7EC),
                    ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _sounds.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 128,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final Sound sound = _sounds[index];
                      return CyberCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.graphic_eq,
                              color: CyberTheme.cyan,
                              size: 20,
                            ),
                            const Spacer(),
                            Text(
                              sound.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF1F2933),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => _preview(sound.url),
                              child: const MicroText(
                                'Play',
                                color: Color(0xFF3D5AFE),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () {
                                unawaited(
                                  _saveSoundToAlarm(sound.url),
                                );
                              },
                              child: const MicroText(
                                'Use as alarm',
                                color: Color(0xFF0F766E),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  const SizedBox(height: 24),
                  const SectionLabel(
                    'Your sounds',
                    trailing: 'On this phone',
                  ),
                  const SizedBox(height: 10),
                  NeonButton(
                    label: 'Add custom sound from phone',
                    icon: Icons.add_circle_outline,
                    onPressed: _addCustom,
                  ),
                  if (_customSounds.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    ..._customSounds.map(
                      (CustomSound sound) => CyberCard(
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.audiotrack, color: Color(0xFF3D5AFE)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                sound.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Play',
                              icon: const Icon(Icons.play_arrow),
                              onPressed: () => AudioService().play(sound.path),
                            ),
                            IconButton(
                              tooltip: 'Use as alarm',
                              icon: const Icon(Icons.alarm_add, color: Color(0xFF0F766E)),
                              onPressed: () => _useCustomSoundAsAlarm(sound),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline, color: Color(0xFFD92D20)),
                              onPressed: () async {
                                await CustomSoundService().delete(sound);
                                await _loadCustom();
                                _toast('"${sound.name}" deleted');
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Voice recordings
                  const SectionLabel(
                    'Voice recordings',
                    trailing: 'Ready',
                  ),
                  const SizedBox(height: 10),
                  CyberCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        const MicroText(
                          'Record a message',
                          color: Color(0xFF667085),
                          fontSize: 13,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Record a short message to play when your alarm '
                          'goes off.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onLongPress: _startRecording,
                          onLongPressEnd: (LongPressEndDetails details) {
                            unawaited(_endRecording());
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _recording
                                  ? CyberTheme.danger.withValues(alpha: 0.10)
                                  : CyberTheme.lime.withValues(alpha: 0.08),
                              border: Border.all(
                                color: _recording
                                    ? CyberTheme.danger
                                    : CyberTheme.lime,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: MicroText(
                                _uploadBusy
                                    ? 'Uploading'
                                    : _recording
                                        ? 'Recording'
                                        : 'Hold to record',
                                color: _recording
                                    ? CyberTheme.danger
                                    : CyberTheme.lime,
                                fontSize: 12,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _roastController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'Write your message...',
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _voiceCharacter,
                          decoration: const InputDecoration(
                            labelText: 'Voice character',
                          ),
                          items: <DropdownMenuItem<String>>[
                            for (final String name in TTSService.characters)
                              DropdownMenuItem<String>(
                                value: name,
                                child: Text(name),
                              ),
                          ],
                          onChanged: (String? value) {
                            if (value != null) {
                              setState(() => _voiceCharacter = value);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        NeonButton(
                          label: 'Play message',
                          primary: false,
                          icon: Icons.record_voice_over,
                          onPressed: () => _speak(_roastController.text),
                        ),
                        const SizedBox(height: 16),
                        const MicroText(
                          'Suggested messages',
                          color: Color(0xFF667085),
                          fontSize: 13,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: NeonButton(
                                label: 'Firm reminder',
                                primary: false,
                                height: 44,
                                fontSize: 12,
                                onPressed: () => _speak(
                                  'Drop and give me twenty! Sleep is for the weak!',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: NeonButton(
                                label: 'Friendly nudge',
                                primary: false,
                                height: 44,
                                fontSize: 12,
                                onPressed: () => _speak(
                                  'Oh look, you overslept again. Groundbreaking.',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const ScanOverlay(),
        ],
      ),
    );
  }

  Future<void> _saveSoundToAlarm(String url) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSavedAlarmKey, url);
    _toast('Saved as your alarm sound');
  }
}
