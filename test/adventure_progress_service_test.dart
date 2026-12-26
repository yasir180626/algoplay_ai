import 'package:algoplay_ai/services/adventure_progress_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('init restores and bounds saved level and stars', () async {
    SharedPreferences.setMockInitialValues({
      'adventure_unlocked_level': 8,
      'adventure_level_stars_1': 5,
      'adventure_level_stars_2': 2,
    });

    await AdventureProgressService.init();

    expect(AdventureProgressService.unlockedLevel.value, 5);
    expect(AdventureProgressService.getStars(1), 3);
    expect(AdventureProgressService.getStars(2), 2);
    expect(AdventureProgressService.getStars(3), 0);
  });

  test('completion unlocks the next level and keeps the best stars', () async {
    SharedPreferences.setMockInitialValues({
      'adventure_unlocked_level': 1,
      'adventure_level_stars_1': 2,
    });
    await AdventureProgressService.init();

    await AdventureProgressService.completeLevel(1, 1);
    expect(AdventureProgressService.unlockedLevel.value, 2);
    expect(AdventureProgressService.getStars(1), 2);

    await AdventureProgressService.completeLevel(1, 3);
    expect(AdventureProgressService.unlockedLevel.value, 2);
    expect(AdventureProgressService.getStars(1), 3);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('adventure_unlocked_level'), 2);
    expect(prefs.getInt('adventure_level_stars_1'), 3);
  });
}
