import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:flutter/material.dart';

import '../services/character_state.dart';
import '../services/firebase_service.dart';
import '../services/lobby_bgm_service.dart';
import '../utils/fullscreen_helper.dart';
import 'character/character_screen.dart';
import 'map_screen.dart';
import 'achievement_screen.dart';
import 'ai tutor/EmoAiScreen.dart';
import 'profil/profile_screen.dart';
import 'ai tutor/emo_state.dart';
import 'settings/game_settings_screen.dart';
import 'unity_game_screen.dart';
import '../widgets/animated_emo_character.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  final AudioPlayer _characterAudioPlayer = AudioPlayer();
  StreamSubscription<Map<String, dynamic>?>? _profileSubscription;
  Map<String, dynamic> _playerProfile = <String, dynamic>{};

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    unawaited(LobbyBgmService.instance.playIfEnabled());
    unawaited(_loadSelectedCharacter());
    loadSelectedEmo();
    _profileSubscription = FirebaseService.streamPlayerData().listen(
      (profile) {
        if (!mounted || profile == null) return;
        setState(() => _playerProfile = profile);
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Gagal menerima profil lobby: $error\n$stackTrace');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data akun gagal dimuat.')),
        );
      },
    );
  }

  Future<void> _loadSelectedCharacter() async {
    try {
      await loadSelectedCharacter();
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat karakter pemain: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Karakter pemain gagal dimuat.')),
      );
    }
  }

  Future<void> _playCharacterSound(String characterName) async {
    final sound = characterName == 'milo'
        ? 'audio/sfx/character_female.mp3'
        : 'audio/sfx/character_male.mp3';

    try {
      await _characterAudioPlayer.stop();
      await _characterAudioPlayer.play(AssetSource(sound), volume: 0.75);
    } catch (error, stackTrace) {
      debugPrint('Gagal memutar suara karakter: $error\n$stackTrace');
    }
  }

  @override
  void dispose() {
    _characterAudioPlayer.dispose();
    final profileSubscription = _profileSubscription;
    if (profileSubscription != null) {
      unawaited(profileSubscription.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071426),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // =====================================================
          // BACKGROUND
          // =====================================================
          Image.asset('assets/backgrounds/05_main_menu.png', fit: BoxFit.cover),

          // Overlay Gradien agar UI lebih kontras
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.25),
                  Colors.transparent,
                  Colors.black.withOpacity(0.40),
                ],
              ),
            ),
          ),

          // =====================================================
          // UI RESPONSIF
          // =====================================================
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;

              // Breakpoint khusus HP Lanskap
              final isShort = height < 380; // HP lanskap berlayar pendek
              final isCompactWidth =
                  width < 650; // HP lanskap dengan aspect ratio sempit

              // Ukuran dinamis berbasis tinggi & lebar layar
              final playerInfoWidth = isCompactWidth ? width * 0.38 : 200.0;
              final logoWidth =
                  isShort ? 140.0 : (isCompactWidth ? 170.0 : 210.0);
              final bottomBarHeight = isShort ? 46.0 : 54.0;

              return Stack(
                children: [
                  // 1. TOP LEFT - PLAYER INFO
                  Positioned(
                    left: 12,
                    top: 10,
                    child: _playerInfo(
                      context,
                      width: playerInfoWidth,
                      isShort: isShort,
                      profile: _playerProfile,
                    ),
                  ),

                  // 2. TOP RIGHT - STATUS BOXES & SETTINGS
                  Positioned(
                    right: 12,
                    top: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _statusBox(
                          icon: Icons.monetization_on_rounded,
                          value:
                              '${(_playerProfile['coins'] as num?)?.toInt() ?? 0}',
                          color: const Color(0xFFFFD43B),
                          isShort: isShort,
                        ),
                        SizedBox(width: isShort ? 4 : 8),
                        _statusBox(
                          icon: Icons.local_fire_department_rounded,
                          value:
                              '${(_playerProfile['streak'] as num?)?.toInt() ?? 0}',
                          color: const Color(0xFFFF8A24),
                          isShort: isShort,
                        ),
                        SizedBox(width: isShort ? 4 : 8),
                        _settingsButton(context, isShort: isShort),
                      ],
                    ),
                  ),

                  // 3. CENTER - LOGO
                  Positioned(
                    top: isShort ? 8 : 12,
                    left: 0,
                    right: 0,
                    child: Center(child: _gameLogo(width: logoWidth)),
                  ),

                  // 4. CENTER - KARAKTER UTAMA PEMAIN (3D ModelViewer)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: MediaQuery.sizeOf(context).height * 0.22,
                    child: Center(
                      child: ValueListenableBuilder<String>(
                        valueListenable:
                            CharacterStateService.selectedCharacterName,
                        builder: (context, characterName, child) {
                          final selectedCharacter = characterName.toLowerCase();
                          final cameraDistance = isShort ? '3.95m' : '3.35m';
                          return SizedBox(
                            width: 220,
                            height: 250,
                            child: Listener(
                              onPointerSignal: (event) {
                                if (kIsWeb && event is PointerScrollEvent) {
                                  event.respond(allowPlatformDefault: false);
                                }
                              },
                              onPointerDown: (_) {
                                _playCharacterSound(selectedCharacter);
                              },
                              child: ModelViewer(
                                key: ValueKey('${selectedCharacter}_$isShort'),
                                src: 'assets/characters/$selectedCharacter.glb',
                                alt: 'Karakter 3D $characterName',
                                autoPlay: true,
                                autoRotate: false,
                                cameraControls: false,
                                disableZoom: true,
                                disablePan: true,
                                interactionPrompt: InteractionPrompt.none,
                                cameraTarget: '0m 0.95m 0m',
                                cameraOrbit: '0deg 85deg $cameraDistance',
                                minCameraOrbit: 'auto 85deg $cameraDistance',
                                maxCameraOrbit: 'auto 85deg $cameraDistance',
                                backgroundColor: Colors.transparent,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // 5. KARAKTER EMO AI (BERDIRI MANDIRI DI KANAN)
                  Positioned(
                    left: width * 0.52,
                    right: width * 0.24,
                    top: isShort ? height * 0.28 : height * 0.30,
                    bottom:
                        isShort ? bottomBarHeight + 20 : bottomBarHeight + 28,
                    child: Center(
                      child: ValueListenableBuilder<Map<String, dynamic>?>(
                        valueListenable: selectedEmoCharacter,
                        builder: (context, emo, child) {
                          final currentEmo = emo ?? emoCharacterList.first;

                          return AnimatedEmoCharacter(
                            key: ValueKey(currentEmo['id']),
                            imageAsset: currentEmo['imageAsset'] as String,
                            color: currentEmo['color'] as Color,
                            fallbackIcon: currentEmo['icon'] as IconData,
                            size: (height * 0.25)
                                .clamp(90.0, isShort ? 120.0 : 170.0)
                                .toDouble(),
                          );
                        },
                      ),
                    ),
                  ),

                  // 6. MID RIGHT - MISSION PANEL
                  Positioned(
                    right: 12,
                    top: isShort ? height * 0.28 : height * 0.25,
                    child: _missionPanel(
                      context,
                      width: isShort ? 140 : 165,
                      isShort: isShort,
                    ),
                  ),

                  // 7. BOTTOM MENU BAR
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: isShort ? 6 : 12,
                    child: _bottomMenu(
                      context,
                      isShort: isShort,
                      height: bottomBarHeight,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================
  // PLAYER INFO WIDGET
  // ===========================================================
  Widget _playerInfo(
    BuildContext context, {
    required double width,
    required bool isShort,
    required Map<String, dynamic> profile,
  }) {
    final avatarSize = isShort ? 32.0 : 40.0;
    final displayName = profile['displayName'] as String? ?? 'Player';
    final level = (profile['level'] as num?)?.toInt() ?? 1;
    final xp = (profile['xp'] as num?)?.toInt() ?? 0;
    final progress = _levelProgress(level, xp);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          );
        },
        child: Container(
          width: width,
          padding: EdgeInsets.all(isShort ? 5 : 7),
          decoration: BoxDecoration(
            color: const Color(0xFF082A50).withOpacity(0.92),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF0879C9), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.30),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF163C69),
                  border: Border.all(
                    color: const Color(0xFFFFD43B),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: isShort ? 20 : 24,
                ),
              ),
              const SizedBox(width: 7),

              // Detail Info
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isShort ? 12 : 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Lv. $level · $xp XP',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: isShort ? 8.5 : 9.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    // Progress XP
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        height: isShort ? 4 : 5,
                        color: Colors.black.withOpacity(0.4),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF00D9FF), Color(0xFF35D07F)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _levelProgress(int level, int xp) {
    const thresholds = <int>[
      0,
      100,
      250,
      450,
      700,
      1000,
      1400,
      1900,
      2500,
      3200
    ];
    final currentIndex = (level - 1).clamp(0, thresholds.length - 1);
    final currentThreshold = thresholds[currentIndex];
    final nextThreshold = currentIndex + 1 < thresholds.length
        ? thresholds[currentIndex + 1]
        : currentThreshold;
    if (nextThreshold == currentThreshold) return 1;
    return ((xp - currentThreshold) / (nextThreshold - currentThreshold))
        .clamp(0.0, 1.0)
        .toDouble();
  }

  // ===========================================================
  // STATUS BOX WIDGET
  // ===========================================================
  Widget _statusBox({
    required IconData icon,
    required String value,
    required Color color,
    required bool isShort,
  }) {
    return Container(
      height: isShort ? 30 : 34,
      padding: EdgeInsets.symmetric(horizontal: isShort ? 6 : 9),
      decoration: BoxDecoration(
        color: const Color(0xFF082A50).withOpacity(0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: isShort ? 16 : 18),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: isShort ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================
  // SETTINGS BUTTON
  // ===========================================================
  Widget _settingsButton(BuildContext context, {required bool isShort}) {
    final size = isShort ? 30.0 : 34.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF082A50).withOpacity(0.95),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.settings_rounded,
          color: Colors.white,
          size: isShort ? 16 : 18,
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const GameSettingsScreen(),
            ),
          );
        },
      ),
    );
  }

  // ===========================================================
  // GAME LOGO WIDGET
  // ===========================================================
  Widget _gameLogo({double width = 200}) {
    return Image.asset(
      'assets/backgrounds/04_logo.png',
      width: width,
      fit: BoxFit.contain,
    );
  }

  // ===========================================================
  // MISSION PANEL WIDGET
  // ===========================================================
  Widget _missionPanel(
    BuildContext context, {
    required double width,
    required bool isShort,
  }) {
    return Container(
      width: width,
      padding: EdgeInsets.all(isShort ? 8 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFF082A50).withOpacity(0.93),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1D7CC5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.30),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lanjutkan Misi',
            style: TextStyle(
              color: Colors.white70,
              fontSize: isShort ? 8.5 : 9.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Beginner Forest',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: isShort ? 11.5 : 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: isShort ? 6 : 8),
          SizedBox(
            width: double.infinity,
            height: isShort ? 28 : 32,
            child: ElevatedButton(
              onPressed: () {
                final selectedCharacter =
                    CharacterStateService.selectedCharacterName.value;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UnityGameScreen(
                      selectedCharacter: selectedCharacter,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC928),
                foregroundColor: const Color(0xFF082A50),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
                elevation: 2,
              ),
              child: Text(
                'PLAY',
                style: TextStyle(
                  fontSize: isShort ? 11 : 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================
  // BOTTOM MENU WIDGET
  // ===========================================================
  Widget _bottomMenu(
    BuildContext context, {
    required bool isShort,
    required double height,
  }) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: _bottomButton(
              icon: Icons.person_rounded,
              title: 'Character',
              color: const Color(0xFF35D07F),
              isShort: isShort,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CharacterScreen(),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _bottomButton(
              icon: Icons.map_rounded,
              title: isShort ? 'Peta' : 'World Map',
              color: const Color(0xFF00D9FF),
              isShort: isShort,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MapScreen()),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _bottomButton(
              icon: Icons.emoji_events_rounded,
              title: isShort ? 'Lencana' : 'Achievement',
              color: const Color(0xFFFFD43B),
              isShort: isShort,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AchievementScreen()),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _bottomButton(
              icon: Icons.smart_toy_rounded,
              title: 'AI Tutor',
              color: const Color(0xFF8B5CF6),
              isShort: isShort,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EmoAiScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================
  // BOTTOM BUTTON WIDGET
  // ===========================================================
  Widget _bottomButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    required bool isShort,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF082A50).withOpacity(0.94),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.65), width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: isShort ? 18 : 22),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isShort ? 10 : 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
