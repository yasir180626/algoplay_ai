import 'package:flutter/material.dart';

class UnityGameScreen extends StatefulWidget {
  final String selectedCharacter;
  final int level;

  const UnityGameScreen({
    super.key,
    required this.selectedCharacter,
    this.level = 1,
  });

  @override
  State<UnityGameScreen> createState() => _UnityGameScreenState();
}

class _UnityGameScreenState extends State<UnityGameScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        title: const Text('Mode Petualangan 3D'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Text(
          'Modul Unity 3D untuk ${widget.selectedCharacter} '
          '(Level ${widget.level}) belum terpasang.',
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }
}