import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:algoplay_ai/services/progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resetProgress clears saved and in-memory progress', () async {
    SharedPreferences.setMockInitialValues({
      'completed_missions_set': ['mission-1'],
      'total_user_xp': 240,
      'user_level_rank': 2,
      'game_settings_language': 'English',
    });
    ProgressService.completedMissionsNotifier.value = {'mission-1'};
    ProgressService.totalXpNotifier.value = 240;
    ProgressService.userLevelNotifier.value = 2;

    await ProgressService.resetProgress();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('completed_missions_set'), isNull);
    expect(prefs.getInt('total_user_xp'), isNull);
    expect(prefs.getInt('user_level_rank'), isNull);
    expect(prefs.getString('game_settings_language'), 'English');
    expect(ProgressService.completedMissionsNotifier.value, isEmpty);
    expect(ProgressService.totalXpNotifier.value, 0);
    expect(ProgressService.userLevelNotifier.value, 1);
  });
}
