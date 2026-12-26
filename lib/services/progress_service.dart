import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressService {
  static const String _completedMissionsKey = 'completed_missions_set';
  static const String _userXpKey = 'total_user_xp';
  static const String _userLevelKey = 'user_level_rank';

  // ValueNotifier untuk sinkronisasi UI secara real-time
  static final ValueNotifier<int> totalXpNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<int> userLevelNotifier = ValueNotifier<int>(1);
  static final ValueNotifier<Set<String>> completedMissionsNotifier =
      ValueNotifier<Set<String>>({});

  /// Inisialisasi data progress dari penyimpanan lokal
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> savedMissions =
        prefs.getStringList(_completedMissionsKey) ?? [];
    completedMissionsNotifier.value = savedMissions.toSet();

    totalXpNotifier.value = prefs.getInt(_userXpKey) ?? 0;
    userLevelNotifier.value = prefs.getInt(_userLevelKey) ?? 1;
  }

  /// Mengecek apakah misi tertentu sudah pernah diselesaikan
  static bool isMissionCompleted(String missionId) {
    return completedMissionsNotifier.value.contains(missionId);
  }

  /// Anti-Exploit XP Engine: Klaim XP hanya diberikan 1 kali per ID Misi
  static Future<bool> completeMission({
    required String missionId,
    required int xpReward,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentCompleted = Set<String>.from(completedMissionsNotifier.value);

    // Jika misi sudah pernah diselesaikan sebelumnya, batalkan penambahan XP
    if (currentCompleted.contains(missionId)) {
      debugPrint(
          'PROTEKSI XP: Misi $missionId sudah pernah diklaim sebelumnya.');
      return false;
    }

    // 1. Tandai Misi Selesai
    currentCompleted.add(missionId);
    completedMissionsNotifier.value = currentCompleted;
    await prefs.setStringList(_completedMissionsKey, currentCompleted.toList());

    // 2. Tambahkan XP
    final newXp = totalXpNotifier.value + xpReward;
    totalXpNotifier.value = newXp;
    await prefs.setInt(_userXpKey, newXp);

    // 3. Kalkulasi Level Pemain (Tiap 200 XP = Naik Level)
    final calculatedLevel = (newXp / 200).floor() + 1;
    if (calculatedLevel != userLevelNotifier.value) {
      userLevelNotifier.value = calculatedLevel;
      await prefs.setInt(_userLevelKey, calculatedLevel);
    }

    return true; // Berhasil klaim XP pertama kali
  }

  /// Menghapus progres misi, XP, dan level tersimpan di perangkat.
  static Future<void> resetProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completedMissionsKey);
    await prefs.remove(_userXpKey);
    await prefs.remove(_userLevelKey);

    completedMissionsNotifier.value = {};
    totalXpNotifier.value = 0;
    userLevelNotifier.value = 1;
  }
}
