import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_service.dart';

/// State manajemen global untuk karakter aktif di Lobby (Milo / Timo)
/// serta sinkronisasi antara model 3D (.glb), Unity, dan penyimpanan lokal.
class CharacterStateService {
  CharacterStateService._();

  static const String _prefCharacterNameKey = 'selected_character_name';
  static const String _prefUnityCharacterKey = 'KarakterDipilih';
  static const String _prefCharacterAssetKey = 'selected_character_asset';
  static const String _prefFlameSpriteKey = 'selected_character';

  static final ValueNotifier<String> selectedCharacterName =
      ValueNotifier<String>('Timo');

  static bool _loaded = false;

  /// Normalisasi nama karakter menjadi tepat "Milo" atau "Timo".
  static String normalizeName(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('milo') || lower.contains('female')) {
      return 'Milo';
    }
    return 'Timo';
  }

  /// Path model 3D (.glb) di folder assets/characters/ untuk widget ModelViewer.
  static String modelAssetFor(String characterName) {
    return normalizeName(characterName) == 'Milo'
        ? 'assets/characters/milo.glb'
        : 'assets/characters/timo.glb';
  }

  /// Path sprite 2D untuk fallback / mode Flame 2D agar tetap kompatibel.
  static String spriteAssetFor(String characterName) {
    return normalizeName(characterName) == 'Milo'
        ? 'characters/player_female.png'
        : 'characters/player_front.png';
  }

  /// Memuat karakter terakhir yang tersimpan di SharedPreferences.
  static Future<String> load({bool forceRefresh = false}) async {
    if (_loaded && !forceRefresh) {
      return selectedCharacterName.value;
    }

    String? saved;
    if (FirebaseService.currentUser != null) {
      final profile = await FirebaseService.getPlayerData();
      saved = profile?['selectedCharacter'] as String?;
    }

    final prefs = await SharedPreferences.getInstance();
    saved ??= prefs.getString(_prefCharacterNameKey) ??
        prefs.getString(_prefUnityCharacterKey) ??
        prefs.getString(_prefCharacterAssetKey) ??
        prefs.getString(_prefFlameSpriteKey) ??
        'Timo';

    final normalized = normalizeName(saved);
    selectedCharacterName.value = normalized;
    _loaded = true;
    return normalized;
  }

  /// Menyimpan karakter terpilih ("Milo" atau "Timo") ke SharedPreferences.
  static Future<void> setCharacter(String name) async {
    final normalized = normalizeName(name);
    await FirebaseService.selectCharacter(normalized.toLowerCase());
    selectedCharacterName.value = normalized;
    _loaded = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCharacterNameKey, normalized);
    await prefs.setString(_prefUnityCharacterKey, normalized);
    await prefs.setString(_prefCharacterAssetKey, modelAssetFor(normalized));
    await prefs.setString(_prefFlameSpriteKey, spriteAssetFor(normalized));
  }

  /// Mengganti karakter aktif secara bergantian antara Milo dan Timo.
  static Future<String> toggleCharacter() async {
    final next = selectedCharacterName.value == 'Milo' ? 'Timo' : 'Milo';
    await setCharacter(next);
    return next;
  }
}
