import 'dart:async';

import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_service.dart';

class AdventureProgressService {
  static const String _unlockedKey = 'adventure_unlocked_level';
  static const String _starsKey = 'adventure_level_stars';

  static final ValueNotifier<int> unlockedLevel = ValueNotifier<int>(1);
  static final ValueNotifier<Map<int, int>> levelStars =
      ValueNotifier<Map<int, int>>({});
  static StreamSubscription<Map<String, dynamic>?>? _profileSubscription;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    unlockedLevel.value = (prefs.getInt(_unlockedKey) ?? 1).clamp(1, 5).toInt();

    final savedStars = <int, int>{};
    for (var level = 1; level <= 5; level++) {
      savedStars[level] =
          (prefs.getInt('${_starsKey}_$level') ?? 0).clamp(0, 3).toInt();
    }

    levelStars.value = savedStars;

    if (Firebase.apps.isEmpty || !FirebaseService.isLoggedIn) return;

    final profile = await FirebaseService.getPlayerData();
    if (profile != null) _applyProfile(profile);

    await _profileSubscription?.cancel();
    _profileSubscription = FirebaseService.streamPlayerData().listen(
      (profile) {
        if (profile != null) _applyProfile(profile);
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Gagal menerima progres Firestore: $error\n$stackTrace');
      },
    );
  }

  static bool isUnlocked(int level) =>
      level >= 1 && level <= unlockedLevel.value && level <= 5;

  static int getStars(int level) => levelStars.value[level] ?? 0;

  static Future<bool> recordChallengeResult({
    required int level,
    required bool passed,
    required int score,
  }) async {
    final awarded = await FirebaseService.recordChallengeResult(
      level: level,
      passed: passed,
      score: score,
    );
    if (!awarded) return false;

    final profile = await FirebaseService.getPlayerData();
    if (profile != null) _applyProfile(profile);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('${_starsKey}_$level', 3);
    final updatedStars = Map<int, int>.from(levelStars.value);
    updatedStars[level] = 3;
    levelStars.value = updatedStars;
    return true;
  }

  static Future<void> completeLevel(int level, int stars) async {
    if (level < 1 || level > 5) return;
    if (stars <= 0) return;

    if (level <= 3 && Firebase.apps.isNotEmpty && FirebaseService.isLoggedIn) {
      await recordChallengeResult(
        level: level,
        passed: stars > 0,
        score: 100,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final safeStars = stars.clamp(0, 3).toInt();
    final oldStars = getStars(level);
    final newStars = safeStars > oldStars ? safeStars : oldStars;
    final currentUnlockedLevel = unlockedLevel.value;
    final newUnlockedLevel = level >= currentUnlockedLevel && level < 5
        ? level + 1
        : currentUnlockedLevel;

    if (newStars > oldStars) {
      await prefs.setInt('${_starsKey}_$level', newStars);
    }
    if (newUnlockedLevel != currentUnlockedLevel) {
      await prefs.setInt(_unlockedKey, newUnlockedLevel);
    }

    final updatedStars = Map<int, int>.from(levelStars.value);
    updatedStars[level] = newStars;
    levelStars.value = updatedStars;
    unlockedLevel.value = newUnlockedLevel;
  }

  static void _applyProfile(Map<String, dynamic> profile) {
    unlockedLevel.value =
        ((profile['unlockedLevel'] as num?)?.toInt() ?? 1).clamp(1, 5);

    final updatedStars = Map<int, int>.from(levelStars.value);
    final completedLevels = profile['completedLevels'] as List? ?? [];
    for (final value in completedLevels.whereType<num>()) {
      final level = value.toInt();
      if (level >= 1 && level <= 5 && (updatedStars[level] ?? 0) == 0) {
        updatedStars[level] = 1;
      }
    }
    levelStars.value = updatedStars;
  }
}
