import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

import '../models/mission_model.dart';
import '../services/progress_service.dart';
import '../utils/fullscreen_helper.dart';
import 'adventure/challenge_screen.dart';
import 'code_puzzle_screen.dart';

class UnityGameScreen extends StatefulWidget {
  final String selectedCharacter;

  const UnityGameScreen({
    super.key,
    required this.selectedCharacter,
  });

  @override
  State<UnityGameScreen> createState() => _UnityGameScreenState();
}

class _UnityGameScreenState extends State<UnityGameScreen> {
  static const Map<String, MissionModel> _questCatalog = {
    'w1_m1': MissionModel(
      id: 'w1_m1',
      title: 'Misi 1: Perintah Output Pertama',
      description:
          'Susun potongan blok kode agar karaktermu berhasil menampilkan "Halo Dunia!".',
      learningSummary:
          'Fungsi print() digunakan untuk menampilkan teks ke layar output.',
      type: ChallengeType.codePuzzle,
      xpReward: 50,
      mapPosition: Offset.zero,
    ),
    'w1_m2': MissionModel(
      id: 'w1_m2',
      title: 'Misi 2: Menyusun Variabel',
      description: 'Susun baris kode dengan tipe data String dan print() yang benar.',
      learningSummary:
          'Variabel String menyimpan data teks sebelum dicetak menggunakan print().',
      type: ChallengeType.quiz,
      xpReward: 75,
      mapPosition: Offset.zero,
    ),
    'w1_m3': MissionModel(
      id: 'w1_m3',
      title: 'Misi 3: Gerbang Logika',
      description: 'Perbaiki struktur fungsi main() agar gerbang dunia terbuka.',
      learningSummary:
          'Setiap blok fungsi diawali kurung kurawal buka { dan diakhiri tutup }.',
      type: ChallengeType.bugHunter,
      xpReward: 100,
      mapPosition: Offset.zero,
    ),
  };

  Timer? _initialSyncTimer;
  Timer? _overlayDismissTimer;
  bool _characterSent = false;
  bool _isUnityReady = false;
  bool _isNavigatingToQuest = false;

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    ProgressService.init();

    // Resume Unity jika sebelumnya pernah dibuka dan dipause di memori
    try {
      resumeUnity();
    } catch (_) {}

    // Kirim karakter terpilih setelah EmbedUnity selesai mount di tree
    _initialSyncTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted && !_characterSent) {
        _dispatchCharacterToUnity();
      }
    });

    // Pastikan overlay loading tidak menutupi game terlalu lama meski Unity tidak kirim ack
    _overlayDismissTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_isUnityReady) {
        setState(() => _isUnityReady = true);
      }
    });
  }

  @override
  void dispose() {
    _initialSyncTimer?.cancel();
    _overlayDismissTimer?.cancel();
    super.dispose();
  }

  void _dispatchCharacterToUnity() {
    _characterSent = true;
    try {
      sendToUnity(
        'LobyManager',
        'PilihKarakterDariFlutter',
        widget.selectedCharacter,
      );
      // Cadangan bila Unity sudah berada langsung di scene Playground
      sendToUnity(
        'PlayerArmature',
        'PilihKarakterDariFlutter',
        widget.selectedCharacter,
      );
      debugPrint(
        'Flutter -> Unity: PilihKarakterDariFlutter(${widget.selectedCharacter})',
      );
    } catch (e) {
      debugPrint('Gagal mengirim karakter ke Unity: $e');
    }
  }

  void _handleMessageFromUnity(String rawMessage) {
    final message = rawMessage.trim();
    if (!mounted || message.isEmpty) return;

    debugPrint('Unity -> Flutter: $message');

    if (message == 'unity_ready' || message == 'loby_ready') {
      if (!_characterSent) {
        _dispatchCharacterToUnity();
      }
      return;
    }

    if (message == 'playground_ready') {
      if (!_isUnityReady) {
        setState(() => _isUnityReady = true);
      }
      return;
    }

    if (message.startsWith('quest:')) {
      final questId = message.substring('quest:'.length).trim();
      _openQuestScreen(questId);
    }
  }

  Future<void> _openQuestScreen(String questId) async {
    if (_isNavigatingToQuest) return;
    _isNavigatingToQuest = true;

    try {
      pauseUnity();
    } catch (_) {}

    final normalizedId = questId.isEmpty ? 'w1_m1' : questId;
    final mission = _questCatalog[normalizedId] ??
        MissionModel(
          id: normalizedId,
          title: 'Tantangan Algoritma ($normalizedId)',
          description: 'Selesaikan susunan kode berikut untuk mendapatkan XP!',
          learningSummary:
              'Susun urutan perintah kode secara logis agar program berjalan benar.',
          type: ChallengeType.codePuzzle,
          xpReward: 50,
          mapPosition: Offset.zero,
        );

    bool? completed;
    try {
      if (normalizedId == 'w1_m2' || normalizedId.contains('puzzle')) {
        completed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => CodePuzzleScreen(
              onCompleted: (xp) async {
                await ProgressService.completeMission(
                  missionId: mission.id,
                  xpReward: xp,
                );
              },
            ),
          ),
        );
      } else {
        completed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => ChallengeScreen(mission: mission),
          ),
        );
      }
    } finally {
      _isNavigatingToQuest = false;
      FullscreenHelper.enableFullscreen();
      try {
        resumeUnity();
      } catch (_) {}
    }

    if (completed == true && mounted) {
      try {
        sendToUnity('QuestTrigger', 'OnQuestCompletedFromFlutter', normalizedId);
      } catch (_) {}
    }
  }

  void _exitToLobby() {
    try {
      pauseUnity();
    } catch (_) {}
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _exitToLobby();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF071426),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. EMBED UNITY 3D VIEW
            EmbedUnity(
              onMessageFromUnity: _handleMessageFromUnity,
            ),

            // 2. LOADING INDICATOR SAAT TRANSISI AWAL KE PLAYGROUND
            if (!_isUnityReady)
              IgnorePointer(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC081A33),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF00E5FF)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF00E5FF),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Memuat Playground (${widget.selectedCharacter})...',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 3. TOP HUD OVERLAY (TOMBOL KEMBALI & INFO KARAKTER / XP)
            Positioned(
              top: 12,
              left: 14,
              right: 14,
              child: Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _exitToLobby,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD9081A33),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.75),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Lobi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xD9081A33),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFD54F)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_rounded,
                          color: Color(0xFF35D07F),
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          widget.selectedCharacter,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.stars_rounded,
                          color: Color(0xFFFFD54F),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        ValueListenableBuilder<int>(
                          valueListenable: ProgressService.totalXpNotifier,
                          builder: (context, xp, _) => Text(
                            '$xp XP',
                            style: const TextStyle(
                              color: Color(0xFFFFD54F),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
