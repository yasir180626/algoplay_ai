import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdventureProgressService {
  static const String _unlockedKey = 'adventure_unlocked_level';
  static const String _starsKey = 'adventure_level_stars';

  static final ValueNotifier<int> unlockedLevel = ValueNotifier<int>(1);
  static final ValueNotifier<Map<int, int>> levelStars =
      ValueNotifier<Map<int, int>>({});

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    unlockedLevel.value = (prefs.getInt(_unlockedKey) ?? 1).clamp(1, 5).toInt();

    final savedStars = <int, int>{};
    for (var level = 1; level <= 5; level++) {
      savedStars[level] =
          (prefs.getInt('${_starsKey}_$level') ?? 0).clamp(0, 3).toInt();
    }

    levelStars.value = savedStars;
  }

  static bool isUnlocked(int level) =>
      level >= 1 && level <= unlockedLevel.value && level <= 5;

  static int getStars(int level) => levelStars.value[level] ?? 0;

  static Future<void> completeLevel(int level, int stars) async {
    if (level < 1 || level > 5) return;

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
}
