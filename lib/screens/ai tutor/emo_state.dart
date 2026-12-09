import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<Map<String, dynamic>?> selectedEmoCharacter =
    ValueNotifier<Map<String, dynamic>?>(null);

const String _emoKey = 'selected_emo_id';

final List<Map<String, dynamic>> emoCharacterList = [
  {
    'id': 'emo_robot',
    'name': 'EMO Robot',
    'role': 'Asisten Cerdas',
    'icon': Icons.smart_toy_rounded,
    'color': const Color(0xFF00D9FF),
    'imageAsset': 'assets/characters/emo_robot.png',
    'personality': 'ceria, ramah, dan suka memotivasi',
  },
  {
    'id': 'emo_wizard',
    'name': 'EMO Penyihir Kode',
    'role': 'Spesialis Algoritma',
    'icon': Icons.auto_awesome_rounded,
    'color': const Color(0xFFFFD43B),
    'imageAsset': 'assets/characters/emo_wizard.png',
    'personality': 'humoris, suka bercanda dengan analogi sihir',
  },
  {
    'id': 'emo_cyber',
    'name': 'EMO Cyber',  
    'role': 'Pakar Debugging',
    'icon': Icons.psychology_rounded,
    'color': const Color(0xFFB388FF),
    'imageAsset': 'assets/characters/emo_cyber.png',
    'personality': 'ekspresif, detektif gaul, tajam tapi kocak',
  },
];

Future<void> loadSelectedEmo() async {
  final prefs = await SharedPreferences.getInstance();
  final id = prefs.getString(_emoKey) ?? 'emo_robot';
  selectedEmoCharacter.value = emoCharacterList.firstWhere(
    (e) => e['id'] == id,
    orElse: () => emoCharacterList.first,
  );
}

Future<void> saveSelectedEmo(Map<String, dynamic> emo) async {
  selectedEmoCharacter.value = emo;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_emoKey, emo['id'] as String);
}
