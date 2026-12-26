import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LobbyBgmTrack {
  final String id;
  final String title;
  final String assetPath;

  const LobbyBgmTrack({
    required this.id,
    required this.title,
    required this.assetPath,
  });
}

/// Singleton pengelola musik latar (BGM) lobi.
///
/// Untuk menambahkan file musik nyata:
/// 1. Taruh file .mp3 di folder `assets/audio/bgm/` (contoh: `lobby_theme_1.mp3`).
/// 2. Daftarkan asset tersebut di `pubspec.yaml` bagian `flutter -> assets:`.
/// 3. Sesuaikan daftar [tracks] di bawah ini.
class LobbyBgmService {
  LobbyBgmService._();
  static final LobbyBgmService instance = LobbyBgmService._();

  static const String _prefTrackKey = 'lobby_bgm_track';
  static const String _prefMusicEnabledKey = 'game_settings_music';
  static const String _prefVolumeKey = 'game_settings_volume';

  /// Daftar track BGM lobi (placeholder siap pakai hingga file .mp3 ditambahkan).
  static const List<LobbyBgmTrack> tracks = [
    LobbyBgmTrack(
      id: 'lobby_cyber',
      title: 'Cyber Academy (Default)',
      assetPath: 'audio/bgm/lobby_cyber.mp3',
    ),
    LobbyBgmTrack(
      id: 'forest_chill',
      title: 'Beginner Forest Chill',
      assetPath: 'audio/bgm/forest_chill.mp3',
    ),
    LobbyBgmTrack(
      id: 'algo_quest',
      title: 'Algo Quest Adventure',
      assetPath: 'audio/bgm/algo_quest.mp3',
    ),
  ];

  final AudioPlayer _player = AudioPlayer();

  bool _initialized = false;
  bool _isPlaying = false;
  bool _isPausedForGame = false;
  bool _musicEnabled = true;
  double _volume = 0.75;
  String _selectedTrackId = tracks.first.id;

  bool get musicEnabled => _musicEnabled;
  double get volume => _volume;
  String get selectedTrackId => _selectedTrackId;
  bool get isPlaying => _isPlaying;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _selectedTrackId = prefs.getString(_prefTrackKey) ?? tracks.first.id;
      if (!tracks.any((t) => t.id == _selectedTrackId)) {
        _selectedTrackId = tracks.first.id;
      }
      _musicEnabled = prefs.getBool(_prefMusicEnabledKey) ?? true;
      _volume = (prefs.getDouble(_prefVolumeKey) ?? 0.75).clamp(0.0, 1.0);

      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(_volume);
    } catch (e) {
      debugPrint('LobbyBgmService init error: $e');
    }
  }

  LobbyBgmTrack get currentTrack => tracks.firstWhere(
        (t) => t.id == _selectedTrackId,
        orElse: () => tracks.first,
      );

  Future<void> playIfEnabled() async {
    await init();
    if (!_musicEnabled || _isPausedForGame) return;
    await _playCurrentAsset();
  }

  Future<void> _playCurrentAsset() async {
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(_volume);
      await _player.play(AssetSource(currentTrack.assetPath), volume: _volume);
      _isPlaying = true;
    } catch (e) {
      // Aman jika file placeholder .mp3 belum tersedia di assets/audio/bgm/
      _isPlaying = false;
      debugPrint(
        'LobbyBgmService: file BGM "${currentTrack.assetPath}" belum tersedia ($e)',
      );
    }
  }

  Future<void> setTrack(String trackId) async {
    await init();
    if (!tracks.any((t) => t.id == trackId)) return;
    _selectedTrackId = trackId;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefTrackKey, trackId);
    } catch (e) {
      debugPrint('LobbyBgmService setTrack pref error: $e');
    }

    if (_musicEnabled && !_isPausedForGame) {
      await stop();
      await _playCurrentAsset();
    }
  }

  Future<void> setMusicEnabled(bool enabled) async {
    await init();
    _musicEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefMusicEnabledKey, enabled);
    } catch (e) {
      debugPrint('LobbyBgmService setMusicEnabled pref error: $e');
    }

    if (enabled && !_isPausedForGame) {
      await _playCurrentAsset();
    } else {
      await stop();
    }
  }

  Future<void> setVolume(double volume) async {
    await init();
    _volume = volume.clamp(0.0, 1.0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefVolumeKey, _volume);
      await _player.setVolume(_volume);
    } catch (e) {
      debugPrint('LobbyBgmService setVolume error: $e');
    }
  }

  /// Dipanggil saat masuk ke UnityGameScreen agar BGM lobi berhenti sementara.
  Future<void> pauseForGame() async {
    _isPausedForGame = true;
    await pause();
  }

  /// Dipanggil saat keluar dari UnityGameScreen kembali ke lobi.
  Future<void> resumeFromGame() async {
    _isPausedForGame = false;
    if (_musicEnabled) {
      await resume();
    }
  }

  Future<void> pause() async {
    try {
      await _player.pause();
      _isPlaying = false;
    } catch (e) {
      debugPrint('LobbyBgmService pause error: $e');
    }
  }

  Future<void> resume() async {
    await init();
    if (!_musicEnabled) return;
    try {
      await _player.resume();
      _isPlaying = true;
    } catch (_) {
      await _playCurrentAsset();
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
      _isPlaying = false;
    } catch (e) {
      debugPrint('LobbyBgmService stop error: $e');
    }
  }
}
