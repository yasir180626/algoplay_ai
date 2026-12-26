import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../main_menu_screen.dart';
import '../../services/character_state.dart';
import '../../services/firebase_service.dart';
import '../../utils/fullscreen_helper.dart';
import '../ai tutor/emo_state.dart';
import '../settings/game_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  String _playerName = 'Player';
  final String _location = 'Jawa Timur No.32 Angola';
  final String _quote = '"Belajar hari ini, jadi versi terbaik esok!"';
  int _playerLevel = 1;
  int _currentXp = 0;
  int _maxXp = 100;
  int _totalPoints = 0;
  int _streak = 0;

  String _selectedModelAsset = 'assets/characters/timo.glb';
  bool _isModelReady = false;
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<Map<String, dynamic>?>? _profileSubscription;

  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;

  List<Map<String, dynamic>> _badges = [];

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    loadSelectedEmo();
    _loadActiveCharacter();
    _profileSubscription = FirebaseService.streamPlayerData().listen(
      _applyPlayerProfile,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Gagal menerima profil pemain: $error\n$stackTrace');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil pemain gagal dimuat.')),
        );
      },
    );

    _floatController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadActiveCharacter() async {
    try {
      final activeName = await CharacterStateService.load(forceRefresh: true);
      final resolvedAsset = CharacterStateService.modelAssetFor(activeName);
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted) {
        setState(() {
          _selectedModelAsset = resolvedAsset;
          _isModelReady = true;
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat karakter profil: $error\n$stackTrace');
      if (mounted) {
        setState(() => _isModelReady = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Karakter profil gagal dimuat.')),
        );
      }
    }
  }

  void _applyPlayerProfile(Map<String, dynamic>? profile) {
    if (!mounted || profile == null) return;

    final xp = (profile['xp'] as num?)?.toInt() ?? 0;
    final level =
        (profile['level'] as num?)?.toInt() ?? FirebaseService.levelFromXp(xp);
    final currentFloor = _xpAtLevel(level);
    final nextFloor = _xpAtLevel(level + 1);
    final badgeIds = (profile['badges'] as List? ?? []).whereType<String>();

    setState(() {
      _playerName = profile['displayName'] as String? ?? 'Player';
      _playerLevel = level;
      _currentXp =
          (xp - currentFloor).clamp(0, nextFloor - currentFloor).toInt();
      _maxXp = nextFloor - currentFloor;
      _totalPoints = (profile['coins'] as num?)?.toInt() ?? 0;
      _streak = (profile['streak'] as num?)?.toInt() ?? 0;
      _badges = badgeIds.map(_badgePresentation).toList();
    });
  }

  static const List<int> _xpThresholds = <int>[
    0,
    100,
    250,
    450,
    700,
    1000,
    1400,
    1900,
    2500,
    3200,
  ];

  int _xpAtLevel(int level) {
    final index = level - 1;
    if (index < _xpThresholds.length) {
      return _xpThresholds[index.clamp(0, 9).toInt()];
    }
    return _xpThresholds.last + (index - _xpThresholds.length + 1) * 500;
  }

  Map<String, dynamic> _badgePresentation(String id) {
    return switch (id) {
      'logic_starter' => <String, dynamic>{
          'name': 'Logic Starter',
          'icon': Icons.lightbulb_rounded,
          'color': const Color(0xFFFFD54F),
        },
      'zero_bug_run' => <String, dynamic>{
          'name': 'Zero-Bug Run',
          'icon': Icons.bug_report_rounded,
          'color': const Color(0xFF00E676),
        },
      'predict_master' => <String, dynamic>{
          'name': 'Predict Master',
          'icon': Icons.psychology_rounded,
          'color': const Color(0xFF00D9FF),
        },
      _ => <String, dynamic>{
          'name': id,
          'icon': Icons.military_tech_rounded,
          'color': const Color(0xFFAB47BC),
        },
    };
  }

  Future<void> _playCharacterVoice() async {
    final isMilo = _selectedModelAsset.toLowerCase().contains('milo');
    final sfxPath = isMilo
        ? 'audio/sfx/character_female.mp3'
        : 'audio/sfx/character_male.mp3';

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(
        AssetSource(sfxPath),
        volume: 0.75,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _floatController.dispose();
    _audioPlayer.dispose();
    final profileSubscription = _profileSubscription;
    if (profileSubscription != null) {
      unawaited(profileSubscription.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071324),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. LATAR BELAKANG LANDSCAPE
          Image.asset(
            'assets/backgrounds/bg_profil.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF071426), Color(0xFF1A4D7A)],
                ),
              ),
            ),
          ),

          // Vignette gelap halus di seluruh layar agar elemen UI menonjol
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF040D1A).withValues(alpha: 0.65),
                  const Color(0xFF040D1A).withValues(alpha: 0.22),
                  const Color(0xFF040D1A).withValues(alpha: 0.45),
                ],
              ),
            ),
          ),

          // 2. KONTEN UTAMA GAYA MLBB (Panel Gelap Kiri + Karakter Kanan)
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final height = constraints.maxHeight;
                final isShort = height < 390;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          14,
                          isShort ? 48 : 56,
                          14,
                          10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // SISI KIRI: PANEL PROFIL GELAP KONTRAS (GAYA MLBB)
                            Expanded(
                              flex: 52,
                              child: _buildMlbbLeftPanel(isShort),
                            ),
                            const SizedBox(width: 12),
                            // SISI KANAN: PANGGUNG KARAKTER 3D + EMO
                            Expanded(
                              flex: 48,
                              child: _buildCharacterStage(isShort),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // TOP LEFT: Tombol Kembali
                    Positioned(
                      left: 14,
                      top: 8,
                      child: _buildBackButton(context, isShort),
                    ),

                    // TOP RIGHT: Tombol Pengaturan
                    Positioned(
                      right: 14,
                      top: 8,
                      child: _buildSettingsButton(context, isShort),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================
  // PANEL PROFIL KIRI GAYA MLBB (Gelap Kontras & Tajam)
  // ===========================================================
  Widget _buildMlbbLeftPanel(bool isShort) {
    final isMilo = _selectedModelAsset.toLowerCase().contains('milo');
    final avatarAsset = isMilo
        ? 'assets/characters/player_female.png'
        : 'assets/characters/player_front.png';

    return Container(
      padding: EdgeInsets.all(isShort ? 12 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF07162B).withValues(alpha: 0.88),
            const Color(0xFF0B2240).withValues(alpha: 0.84),
            const Color(0xFF05101F).withValues(alpha: 0.90),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF00D9FF).withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: isShort ? 12 : 16),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header: Avatar Berbingkai Emas + Nama + Lokasi + Level
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: isShort ? 52 : 62,
                  height: isShort ? 52 : 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD54F), Color(0xFF00D9FF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D9FF).withValues(alpha: 0.35),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(2.5),
                  child: ClipOval(
                    child: Container(
                      color: const Color(0xFF0D2543),
                      child: Image.asset(
                        avatarAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _playerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isShort ? 18 : 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => _showEditNameDialog(context),
                            child: const Icon(
                              Icons.edit_square,
                              color: Color(0xFF00D9FF),
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: isShort ? 10 : 11,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00B8D4), Color(0xFF0277BD)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Level $_playerLevel · Coder',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: isShort ? 10 : 14),

            // Progress XP Bar dengan Kontras Tinggi
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Experience',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: isShort ? 11 : 12,
                  ),
                ),
                Text(
                  '$_currentXp / $_maxXp XP',
                  style: TextStyle(
                    color: const Color(0xFF40E0FF),
                    fontWeight: FontWeight.w800,
                    fontSize: isShort ? 10.5 : 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (_currentXp / _maxXp).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: const Color(0xFF132F52),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF00E5FF),
                ),
              ),
            ),

            SizedBox(height: isShort ? 10 : 12),

            // Quote Motivasi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF040E1C).withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Text(
                _quote,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: isShort ? 10.5 : 11.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

            SizedBox(height: isShort ? 10 : 14),

            // 3 Kartu Statistik (Hero, Emblem, Points)
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.local_fire_department_rounded,
                    value: '$_streak',
                    label: 'Streak',
                    color: const Color(0xFFFF8A24),
                    isShort: isShort,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.military_tech_rounded,
                    value: '${_badges.length}',
                    label: 'Badges',
                    color: const Color(0xFFCE93D8),
                    isShort: isShort,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.stars_rounded,
                    value: '$_totalPoints',
                    label: 'Coins',
                    color: const Color(0xFFFFD54F),
                    isShort: isShort,
                  ),
                ),
              ],
            ),

            SizedBox(height: isShort ? 10 : 14),

            // Badge Showcase Gaya MLBB Medal
            Text(
              'Koleksi Lencana & Pencapaian',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isShort ? 11 : 12.5,
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 8,
              runSpacing: isShort ? 6 : 8,
              children: _badges.isEmpty
                  ? [
                      const Text(
                        'Selesaikan tantangan untuk mendapat badge.',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ]
                  : _badges.map((badge) {
                      final color = badge['color'] as Color;
                      return Tooltip(
                        message: badge['name'] as String,
                        child: Container(
                          width: isShort ? 34 : 44,
                          height: isShort ? 34 : 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF0A1D36),
                            border: Border.all(
                              color: color.withValues(alpha: 0.75),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.25),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Icon(
                            badge['icon'] as IconData,
                            color: color,
                            size: isShort ? 18 : 22,
                          ),
                        ),
                      );
                    }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================
  // STAGE KARAKTER KANAN (Model 3D Utuh + EMO AI)
  // ===========================================================
  Widget _buildCharacterStage(bool isShort) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stageH = constraints.maxHeight;
        final stageW = constraints.maxWidth;

        return Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // Podium Cahaya Bawah Karakter
            Positioned(
              bottom: 10,
              child: Container(
                width: stageW * 0.65,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF00D9FF).withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Karakter 3D Utama
            Positioned(
              bottom: 14,
              child: SizedBox(
                width: stageW * 0.88,
                height: stageH * 0.90,
                child: !_isModelReady
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF00D9FF),
                        ),
                      )
                    : Listener(
                        onPointerDown: (_) => _playCharacterVoice(),
                        child: ModelViewer(
                          key: ValueKey('profile_$_selectedModelAsset'),
                          src: _selectedModelAsset,
                          alt: 'Karakter 3D Profil',
                          autoPlay: true,
                          autoRotate: false,
                          cameraControls: true,
                          disableZoom: true,
                          disablePan: true,
                          interactionPrompt: InteractionPrompt.none,
                          cameraTarget: '0m 0.95m 0m',
                          cameraOrbit: '0deg 84deg 3.85m',
                          minCameraOrbit: 'auto 84deg 3.85m',
                          maxCameraOrbit: 'auto 84deg 3.85m',
                          backgroundColor: Colors.transparent,
                        ),
                      ),
              ),
            ),

            // EMO AI Melayang di Pojok Kanan Atas
            Positioned(
              right: 8,
              top: 4,
              child: AnimatedBuilder(
                animation: _floatAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _floatAnimation.value),
                    child: child,
                  );
                },
                child: ValueListenableBuilder<Map<String, dynamic>?>(
                  valueListenable: selectedEmoCharacter,
                  builder: (context, emo, child) {
                    final emoPath = emo?['imageAsset'] as String? ??
                        'assets/characters/emo_robot.png';
                    final emoColor =
                        (emo?['color'] as Color?) ?? const Color(0xFF00D9FF);

                    return Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: emoColor.withValues(alpha: 0.45),
                            blurRadius: 18,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        emoPath,
                        height: isShort ? 56 : 74,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.smart_toy_rounded,
                          size: isShort ? 48 : 64,
                          color: emoColor,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isShort,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isShort ? 7 : 10,
        horizontal: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1E38).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: isShort ? 18 : 22),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: isShort ? 12.5 : 14,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: isShort ? 9.5 : 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _goBackToMenu(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainMenuScreen()),
    );
  }

  Widget _buildBackButton(BuildContext context, bool isShort) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _goBackToMenu(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF08213B).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF00D9FF).withValues(alpha: 0.55),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.home_rounded,
              color: Colors.white,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              'Home',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isShort ? 12 : 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsButton(BuildContext context, bool isShort) {
    return Container(
      width: isShort ? 36 : 42,
      height: isShort ? 36 : 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF08213B).withValues(alpha: 0.92),
        border: Border.all(
          color: const Color(0xFF00D9FF).withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 19),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const GameSettingsScreen()),
        ),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final textController = TextEditingController(text: _playerName);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0B2240),
          title: const Text(
            'Ubah Nama Profil',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          content: TextField(
            controller: textController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Masukkan nama...',
              hintStyle: TextStyle(color: Colors.white54),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updated = textController.text.trim();
                if (updated.isNotEmpty) {
                  try {
                    await FirebaseService.updateDisplayName(updated);
                    if (mounted) setState(() => _playerName = updated);
                  } catch (error, stackTrace) {
                    debugPrint('Gagal memperbarui nama profil: '
                        '$error\n$stackTrace');
                    if (!dialogContext.mounted) return;
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('Nama profil gagal disimpan.'),
                      ),
                    );
                    return;
                  }
                }
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }
}
