import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/character_state.dart';
import '../../utils/fullscreen_helper.dart';

final ValueNotifier<String?> selectedCharacterAsset =
    ValueNotifier<String?>(null);

const String _characterKey = 'selected_character_asset';
int _selectionRevision = 0;

/// Membaca karakter yang tersimpan di perangkat.
Future<void> loadSelectedCharacter() async {
  final revision = _selectionRevision;
  final name = await CharacterStateService.load(forceRefresh: true);
  if (revision == _selectionRevision) {
    selectedCharacterAsset.value = CharacterStateService.modelAssetFor(name);
  }
}

/// Menyimpan karakter yang dipilih.
Future<void> saveSelectedCharacter(String imagePath) async {
  _selectionRevision++;
  await CharacterStateService.setCharacter(imagePath);
  final prefs = await SharedPreferences.getInstance();
  final resolved = CharacterStateService.modelAssetFor(imagePath);
  selectedCharacterAsset.value = resolved;
  await prefs.setString(_characterKey, resolved);
}

/// Model data karakter RPG
class _CharacterData {
  final String id;
  final String name;
  final String title;
  final String elementTag;
  final String assetPath;
  final String audioSfx;
  final IconData roleIcon;
  final Color accentColor;
  final List<Color> avatarGradient;
  final String description;
  final bool isLocked;
  final List<Map<String, String>> skills;

  const _CharacterData({
    required this.id,
    required this.name,
    required this.title,
    required this.elementTag,
    required this.assetPath,
    required this.audioSfx,
    required this.roleIcon,
    required this.accentColor,
    required this.avatarGradient,
    required this.description,
    this.isLocked = false,
    required this.skills,
  });
}

class CharacterScreen extends StatefulWidget {
  const CharacterScreen({super.key});

  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen>
    with TickerProviderStateMixin {
  late final AnimationController _idleFloatController;
  late final AnimationController _portalRotateController;
  late final AnimationController _particleController;
  late final AnimationController _bannerSwingController;
  late final AnimationController _pulseGlowController;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<_Particle> _particles = [];
  final Random _rng = Random();

  int _currentIndex = 0;
  bool _isSwitchingCharacter = false;

  final List<_CharacterData> _characters = [
    const _CharacterData(
      id: 'rookie_coder',
      name: 'Timo',
      title: 'Rookie Coder',
      elementTag: 'LOGIC',
      assetPath: 'assets/characters/timo.glb',
      audioSfx: 'audio/sfx/character_male.mp3',
      roleIcon: Icons.terminal_rounded,
      accentColor: Color(0xFF00E5FF),
      avatarGradient: [Color(0xFF0288D1), Color(0xFF00E5FF)],
      description:
          'Programmer muda bersemangat tinggi memecahkan teka-teki logika.',
      isLocked: false,
      skills: [
        {'type': 'xp', 'label': '+5% XP Gain'},
        {'type': 'hp', 'label': '+10 HP'},
        {'type': 'slot', 'label': '+1 Inventory Slot'},
      ],
    ),
    const _CharacterData(
      id: 'cyber_milo',
      name: 'Milo',
      title: 'Logic Specialist',
      elementTag: 'SYNTAX',
      assetPath: 'assets/characters/milo.glb',
      audioSfx: 'audio/sfx/character_female.mp3',
      roleIcon: Icons.auto_awesome_rounded,
      accentColor: Color(0xFFFFB74D),
      avatarGradient: [Color(0xFF7B1FA2), Color(0xFFFF8F00)],
      description: 'Pakar penelusuran bug dan optimasi algoritma rekursif.',
      isLocked: false,
      skills: [
        {'type': 'xp', 'label': '+8% Debug Speed'},
        {'type': 'hp', 'label': '+15 HP'},
        {'type': 'slot', 'label': '+1 Memory Cache'},
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    _initAnimations();
    _initParticles();
    _loadInitialSelection();
  }

  void _initAnimations() {
    _idleFloatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _portalRotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();

    _pulseGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _bannerSwingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )
      ..addListener(() {
        for (final p in _particles) {
          p.update();
        }
      })
      ..repeat();
  }

  void _initParticles() {
    _particles.clear();
    for (int i = 0; i < 35; i++) {
      _particles.add(_Particle(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        speedY: 0.0015 + _rng.nextDouble() * 0.0035,
        radius: 1.5 + _rng.nextDouble() * 2.8,
        color:
            _rng.nextBool() ? const Color(0xFF00E5FF) : const Color(0xFFFFD54F),
        opacity: 0.25 + _rng.nextDouble() * 0.65,
        swingOffset: _rng.nextDouble() * 2 * pi,
      ));
    }
  }

  Future<void> _loadInitialSelection() async {
    await loadSelectedCharacter();
    final saved = selectedCharacterAsset.value;
    if (saved != null) {
      final targetName = CharacterStateService.normalizeName(saved);
      final index = _characters.indexWhere(
        (c) =>
            CharacterStateService.normalizeName(c.name) == targetName &&
            !c.isLocked,
      );
      if (index != -1 && mounted) {
        setState(() => _currentIndex = index);
      }
    }
  }

  Future<void> _changeCharacter(int step) async {
    var nextIndex = (_currentIndex + step) % _characters.length;
    if (nextIndex < 0) nextIndex += _characters.length;
    await _switchCharacter(nextIndex);
  }

  Future<void> _selectSlot(int index) async {
    await _switchCharacter(index);
  }

  Future<void> _switchCharacter(int index) async {
    if (_isSwitchingCharacter || index == _currentIndex) return;
    setState(() {
      _isSwitchingCharacter = true;
    });
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    setState(() {
      _currentIndex = index;
      _isSwitchingCharacter = false;
    });
    _playSound();
  }

  void _playSound([int? index]) {
    final charIndex = index ?? _currentIndex;
    final char = _characters[charIndex];
    try {
      _audioPlayer.stop();
      _audioPlayer.play(
        AssetSource(char.audioSfx),
        volume: 0.75,
      );
    } catch (_) {}
  }

  Future<void> _confirmSelection() async {
    final current = _characters[_currentIndex];
    _playSound();

    try {
      await saveSelectedCharacter(current.assetPath);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error saving character: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan pilihan karakter.')),
      );
    }
  }

  @override
  void dispose() {
    _idleFloatController.dispose();
    _portalRotateController.dispose();
    _pulseGlowController.dispose();
    _bannerSwingController.dispose();
    _particleController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _characters[_currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF040C1A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. LATAR BELAKANG FANTASI KERAJAAN
          _buildFantasyBackground(),

          // 2. PARTIKEL SIHIR MELAYANG
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) => CustomPaint(
              painter: _ParticlePainter(particles: _particles),
            ),
          ),

          // 3. BENDERA KERAJAAN BERAYUN DI KIRI & KANAN ATAS
          _buildSwingingBanner(isLeft: true),
          _buildSwingingBanner(isLeft: false),

          // 4. KONTEN UTAMA RAPI & PROPORSIONAL
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenW = constraints.maxWidth;
                final screenH = constraints.maxHeight;
                final isCompact = screenH < 400;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // HEADER ATAS ("PILIH KARAKTER")
                    Positioned(
                      top: isCompact ? 6 : 10,
                      left: 0,
                      right: 0,
                      child: _buildHeader(isCompact),
                    ),

                    // PANGGUNG KARAKTER UTAMA (TEPAT DI TENGAH LINGKARAN BATU)
                    Positioned(
                      left: screenW * 0.17,
                      right: screenW * 0.25,
                      top: isCompact ? 46 : 56,
                      bottom: isCompact ? 80 : 94,
                      child: _buildCharacterStage(current, isCompact),
                    ),

                    // PANEL STATUS KANAN ("Skill Awal")
                    Positioned(
                      right: 20,
                      top: isCompact ? 64 : 84,
                      bottom: isCompact ? 80 : 94,
                      child: Center(
                        child: _buildSkillPanel(current, isCompact),
                      ),
                    ),

                    // TOMBOL HOME MODERN DI POJOK KIRI BAWAH
                    Positioned(
                      left: 20,
                      bottom: isCompact ? 10 : 14,
                      child: _buildHomeButton(),
                    ),

                    // DOCK PILIHAN KARAKTER MODERN DI TENGAH BAWAH
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: isCompact ? 8 : 12,
                      child: Center(
                        child: _buildBottomSlotDock(isCompact),
                      ),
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

  // ==========================================
  // 1. LATAR BELAKANG KERAJAAN FANTASI
  // ==========================================
  Widget _buildFantasyBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/backgrounds/05_main_menu.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'assets/backgrounds/03_title_screen.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                CustomPaint(painter: _FantasyLandscapePainter()),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: [
                Colors.transparent,
                const Color(0xFF041226).withValues(alpha: 0.32),
                const Color(0xFF020914).withValues(alpha: 0.72),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 70,
          width: 85,
          child: CustomPaint(painter: _MossyPillarPainter()),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 55,
          height: 55,
          child: CustomPaint(painter: _StoneBalustradePainter()),
        ),
      ],
    );
  }

  // ==========================================
  // 2. BENDERA KERAJAAN BERAYUN LEMBUT
  // ==========================================
  Widget _buildSwingingBanner({required bool isLeft}) {
    return Positioned(
      left: isLeft ? 14 : null,
      right: !isLeft ? 14 : null,
      top: 0,
      child: AnimatedBuilder(
        animation: _bannerSwingController,
        builder: (context, child) {
          final angle = sin(_bannerSwingController.value * pi) *
              0.035 *
              (isLeft ? 1 : -1);
          return Transform(
            alignment: isLeft ? Alignment.topLeft : Alignment.topRight,
            transform: Matrix4.identity()..rotateZ(angle),
            child: child,
          );
        },
        child: SizedBox(
          width: 64,
          height: 205,
          child: CustomPaint(
            painter: _RoyalBannerPainter(isLeft: isLeft),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 3. HEADER ATAS: "PILIH KARAKTER"
  // ==========================================
  Widget _buildHeader(bool isCompact) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'PILIH KARAKTER',
          style: TextStyle(
            fontSize: isCompact ? 22 : 25,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
            color: Colors.white,
            shadows: [
              Shadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.9),
                blurRadius: 18,
              ),
              Shadow(
                color: const Color(0xFF00B0FF).withValues(alpha: 0.55),
                blurRadius: 26,
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Pilih karakter favoritmu untuk memulai petualangan',
          style: TextStyle(
            fontSize: isCompact ? 11.5 : 12.5,
            color: Colors.white.withValues(alpha: 0.88),
            letterSpacing: 0.3,
            shadows: const [
              Shadow(
                color: Colors.black,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: 300,
          height: 10,
          child: CustomPaint(painter: _OrnamentalDividerPainter()),
        ),
      ],
    );
  }

  // ==========================================
  // 4. PANGGUNG KARAKTER UTAMA (KEPALA UTUH & PAS DI PODIUM)
  // ==========================================
  Widget _buildCharacterStage(_CharacterData current, bool isCompact) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stageH = constraints.maxHeight;
        final stageW = constraints.maxWidth;

        // Batasi ukuran minimum sesuai ruang yang tersedia agar layar pendek
        // tidak memaksa ModelViewer keluar dari panggung.
        final viewerMaxHeight = min(360.0, stageH);
        final viewerMinHeight = min(220.0, viewerMaxHeight);
        final viewerHeight =
            (stageH * 0.95).clamp(viewerMinHeight, viewerMaxHeight).toDouble();
        final viewerMaxWidth = stageW * 0.76;
        final viewerMinWidth = min(210.0, viewerMaxWidth);
        final viewerWidth = (viewerHeight * 0.95)
            .clamp(viewerMinWidth, viewerMaxWidth)
            .toDouble();

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // A. PORTAL SIHIR DI LANTAI PODIUM
            Positioned(
              bottom: isCompact ? 34 : 42,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _portalRotateController,
                  _pulseGlowController,
                ]),
                builder: (context, _) {
                  final rotation = _portalRotateController.value * 2 * pi;
                  final pulse = 0.94 + _pulseGlowController.value * 0.14;
                  return Transform.scale(
                    scale: pulse,
                    child: SizedBox(
                      width: 240,
                      height: 98,
                      child: CustomPaint(
                        painter: _MagicPortalFloorPainter(
                          rotationAngle: rotation,
                          accentColor: current.accentColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // B. HALO CAHAYA DI BELAKANG KARAKTER
            Positioned(
              bottom: isCompact ? 60 : 74,
              child: AnimatedBuilder(
                animation: _pulseGlowController,
                builder: (context, _) {
                  final auraScale = 0.96 + _pulseGlowController.value * 0.08;
                  return Transform.scale(
                    scale: auraScale,
                    child: Container(
                      width: viewerHeight * 0.82,
                      height: viewerHeight * 0.82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            current.accentColor.withValues(alpha: 0.28),
                            const Color(0xFF0091EA).withValues(alpha: 0.08),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // C. MODEL KARAKTER 3D (KEPALA UTUH, KAKI MENAPAK PORTAL, TANPA IKON JARI)
            Positioned(
              bottom: isCompact ? 48 : 58,
              child: AnimatedBuilder(
                animation: _idleFloatController,
                builder: (context, child) {
                  final dy = sin(_idleFloatController.value * pi) * 2.0;
                  return Transform.translate(
                    offset: Offset(0, -dy),
                    child: child,
                  );
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.95, end: 1.0)
                            .animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: SizedBox(
                    key: ValueKey(current.id),
                    height: viewerHeight,
                    width: viewerWidth,
                    child: _buildCharacterVisual(current),
                  ),
                ),
              ),
            ),

            // D. TOMBOL PANAH KIRI (<) MENGAPIT PANGGUNG
            Positioned(
              left: (stageW * 0.05).clamp(4.0, 32.0),
              child: _buildModernArrowButton(
                icon: Icons.chevron_left_rounded,
                accentColor: current.accentColor,
                onTap: () => _changeCharacter(-1),
              ),
            ),

            // E. TOMBOL PANAH KANAN (>) MENGAPIT PANGGUNG
            Positioned(
              right: (stageW * 0.05).clamp(4.0, 32.0),
              child: _buildModernArrowButton(
                icon: Icons.chevron_right_rounded,
                accentColor: current.accentColor,
                onTap: () => _changeCharacter(1),
              ),
            ),

            // F. PAPAN NAMA KARAKTER MODERN DI BAWAH PODIUM
            Positioned(
              bottom: 4,
              child: _buildModernNameplate(current),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCharacterVisual(_CharacterData current) {
    if (_isSwitchingCharacter) {
      return const Center(child: CircularProgressIndicator());
    }

    final selectedCharacter = current.name.toLowerCase();
    return Listener(
      onPointerDown: (_) => _playSound(),
      child: ModelViewer(
        key: ValueKey('stage_$selectedCharacter'),
        src: 'assets/characters/$selectedCharacter.glb',
        alt: 'Karakter 3D ${current.name}',
        autoPlay: true,
        autoRotate: false,
        cameraControls: true,
        disableZoom: true,
        disablePan: true,
        interactionPrompt: InteractionPrompt.none,
        // Target & jarak kamera disesuaikan agar rambut atas Milo tidak terpotong
        cameraTarget: '0m 0.98m 0m',
        cameraOrbit: '0deg 87deg 3.45m',
        minCameraOrbit: 'auto 87deg 3.45m',
        maxCameraOrbit: 'auto 87deg 3.45m',
        backgroundColor: Colors.transparent,
      ),
    );
  }

  Widget _buildModernArrowButton({
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xE60B1D35),
      shape: CircleBorder(
        side: BorderSide(color: accentColor.withValues(alpha: 0.8), width: 1.5),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: accentColor, size: 28),
        ),
      ),
    );
  }

  Widget _buildModernNameplate(_CharacterData current) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xF0102847),
            Color(0xF5071528),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.9),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD54F).withValues(alpha: 0.28),
            blurRadius: 12,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: current.avatarGradient),
            ),
            child: Icon(current.roleIcon, color: Colors.white, size: 14),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    current.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: current.accentColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: current.accentColor.withValues(alpha: 0.6),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      current.elementTag,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: current.accentColor,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                current.title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7CE0FF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 5. PANEL STATUS KANAN ("Skill Awal")
  // ==========================================
  Widget _buildSkillPanel(_CharacterData current, bool isCompact) {
    return Container(
      width: 224,
      padding: EdgeInsets.fromLTRB(
        16,
        isCompact ? 10 : 12,
        16,
        isCompact ? 12 : 14,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xEB0E2647),
            Color(0xF2071529),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.85),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.20),
            blurRadius: 22,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 24,
            child: Center(
              child: CustomPaint(
                size: const Size(34, 24),
                painter: _CrystalEmblemPainter(),
              ),
            ),
          ),
          const Text(
            'Skill Awal',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            height: 1.5,
            width: 145,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFFFD54F).withValues(alpha: 0.9),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          SizedBox(height: isCompact ? 8 : 11),
          for (final skill in current.skills) ...[
            _buildSkillItem(
              type: skill['type'] as String,
              label: skill['label'] as String,
            ),
            SizedBox(height: isCompact ? 6 : 8),
          ],
          SizedBox(height: isCompact ? 6 : 10),
          _buildSelectActionButton(current),
        ],
      ),
    );
  }

  Widget _buildSkillItem({required String type, required String label}) {
    IconData iconData = Icons.auto_awesome;
    String badgeText = '';

    if (type == 'xp') {
      badgeText = 'XP';
    } else if (type == 'hp') {
      iconData = Icons.favorite_rounded;
    } else {
      iconData = Icons.all_inbox_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B325E), Color(0xFF04162B)],
              ),
              border: Border.all(
                color: const Color(0xFF00E5FF),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Center(
              child: badgeText.isNotEmpty
                  ? Text(
                      badgeText,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF00E5FF),
                      ),
                    )
                  : Icon(
                      iconData,
                      color: const Color(0xFF00E5FF),
                      size: 14,
                    ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectActionButton(_CharacterData current) {
    final isLocked = current.isLocked;

    return _PressableScale(
      onTap: _confirmSelection,
      child: Container(
        width: double.infinity,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: isLocked
              ? const LinearGradient(
                  colors: [Color(0xFF455A64), Color(0xFF263238)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFECB3),
                    Color(0xFFFFCA28),
                    Color(0xFFFF8F00),
                  ],
                ),
          border: Border.all(
            color: isLocked ? Colors.white30 : const Color(0xFFFFF8E1),
            width: 1.4,
          ),
          boxShadow: [
            if (!isLocked)
              BoxShadow(
                color: const Color(0xFFFFA000).withValues(alpha: 0.55),
                blurRadius: 14,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isLocked ? Icons.lock_rounded : Icons.check_circle_rounded,
              size: 17,
              color: isLocked ? Colors.white60 : const Color(0xFF261600),
            ),
            const SizedBox(width: 6),
            Text(
              isLocked ? 'Terkunci' : 'Gunakan Karakter',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: isLocked ? Colors.white60 : const Color(0xFF261600),
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 6. DOCK PILIHAN KARAKTER MODERN (TENGAH BAWAH) & HOME
  // ==========================================
  Widget _buildHomeButton() {
    return _PressableScale(
      onTap: () => Navigator.maybePop(context),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF13335C),
              Color(0xFF081A32),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.85),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
              blurRadius: 12,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(
          Icons.home_rounded,
          color: Color(0xFF00E5FF),
          size: 25,
        ),
      ),
    );
  }

  Widget _buildBottomSlotDock(bool isCompact) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xCC061326),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < _characters.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            _buildModernCharacterCard(index: i, isCompact: isCompact),
          ],
        ],
      ),
    );
  }

  Widget _buildModernCharacterCard({
    required int index,
    required bool isCompact,
  }) {
    final isSelected = index == _currentIndex;
    final char = _characters[index];

    return _PressableScale(
      onTap: () => _selectSlot(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: isCompact ? 132 : 144,
        height: isCompact ? 50 : 56,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: isSelected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF193C6B),
                    Color(0xFF0C213E),
                  ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0B1E38).withValues(alpha: 0.9),
                    const Color(0xFF061224).withValues(alpha: 0.9),
                  ],
                ),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFFD54F)
                : Colors.white.withValues(alpha: 0.15),
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.42),
                blurRadius: 14,
                spreadRadius: 0.5,
              ),
          ],
        ),
        child: Row(
          children: [
            // Avatar Lencana Modern dengan Ring Glow
            Container(
              width: isCompact ? 34 : 38,
              height: isCompact ? 34 : 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: char.avatarGradient,
                ),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFFFF59D)
                      : Colors.white.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: char.accentColor
                        .withValues(alpha: isSelected ? 0.55 : 0.2),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Icon(
                char.roleIcon,
                color: Colors.white,
                size: isCompact ? 18 : 20,
              ),
            ),
            const SizedBox(width: 9),

            // Nama & Role Karakter
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          char.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFFFFE082)
                                : Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFFFFD54F),
                          size: 13,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    char.title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          isSelected ? const Color(0xFF80D8FF) : Colors.white60,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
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

// ==========================================
// WIDGET INTERAKTIF DENGAN SCALE FEEDBACK
// ==========================================
class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressableScale({
    required this.child,
    required this.onTap,
  });

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ==========================================
// PARTIKEL SIHIR (FLOATING PARTICLES)
// ==========================================
class _Particle {
  double x;
  double y;
  double speedY;
  double radius;
  Color color;
  double opacity;
  double swingOffset;

  _Particle({
    required this.x,
    required this.y,
    required this.speedY,
    required this.radius,
    required this.color,
    required this.opacity,
    required this.swingOffset,
  });

  void update() {
    y -= speedY;
    swingOffset += 0.04;
    x += sin(swingOffset) * 0.0006;
    if (y < -0.05) {
      y = 1.05;
      x = Random().nextDouble();
    }
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;

  _ParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final pos = Offset(p.x * size.width, p.y * size.height);
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.radius * 0.8);
      canvas.drawCircle(pos, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}

// ==========================================
// PORTAL SIHIR LANTAI (MAGIC PORTAL FLOOR)
// ==========================================
class _MagicPortalFloorPainter extends CustomPainter {
  final double rotationAngle;
  final Color accentColor;

  _MagicPortalFloorPainter({
    required this.rotationAngle,
    this.accentColor = const Color(0xFF00E5FF),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, 0.42);

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.75),
          const Color(0xFF0091EA).withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 120))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(Offset.zero, 110, glowPaint);

    canvas.save();
    canvas.rotate(rotationAngle);
    final outerRingPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(Offset.zero, 105, outerRingPaint);

    final runeDotPaint = Paint()..color = const Color(0xFFFFD54F);
    for (int i = 0; i < 12; i++) {
      final angle = (i * 2 * pi) / 12;
      final px = cos(angle) * 105;
      final py = sin(angle) * 105;
      canvas.drawCircle(Offset(px, py), 3.5, runeDotPaint);
    }
    canvas.restore();

    canvas.save();
    canvas.rotate(-rotationAngle * 1.4);
    final innerRingPaint = Paint()
      ..color = const Color(0xFF80D8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset.zero, 75, innerRingPaint);

    final starPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final a = (i * 2 * pi) / 6;
      final x = cos(a) * 75;
      final y = sin(a) * 75;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, starPaint);
    canvas.restore();

    final centerRipple = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(Offset.zero, 40, centerRipple);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MagicPortalFloorPainter oldDelegate) =>
      oldDelegate.rotationAngle != rotationAngle ||
      oldDelegate.accentColor != accentColor;
}

// ==========================================
// BENDERA KERAJAAN BIRU EMAS (ROYAL BANNER)
// ==========================================
class _RoyalBannerPainter extends CustomPainter {
  final bool isLeft;

  _RoyalBannerPainter({required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final spearPaint = Paint()..color = const Color(0xFFFFD54F);
    final spearHead = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2 - 12, 16)
      ..lineTo(size.width / 2 + 12, 16)
      ..close();
    canvas.drawPath(spearHead, spearPaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 16, size.width - 8, 8),
        const Radius.circular(3),
      ),
      spearPaint,
    );

    final bannerPath = Path()
      ..moveTo(8, 24)
      ..lineTo(size.width - 8, 24)
      ..lineTo(size.width - 8, size.height - 30)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(8, size.height - 30)
      ..close();

    final bannerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0F3268),
          Color(0xFF092044),
          Color(0xFF041026),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(bannerPath, bannerPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawPath(bannerPath, borderPaint);

    final crestPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final cy = size.height * 0.42;
    final cx = size.width / 2;

    canvas.drawCircle(Offset(cx, cy), 16, crestPaint);
    canvas.drawLine(Offset(cx, cy - 20), Offset(cx, cy + 20), crestPaint);
    canvas.drawLine(
        Offset(cx - 8, cy - 10), Offset(cx + 8, cy - 10), crestPaint);

    final wingPath = Path()
      ..moveTo(cx - 14, cy)
      ..quadraticBezierTo(cx - 20, cy - 12, cx, cy - 14)
      ..quadraticBezierTo(cx + 20, cy - 12, cx + 14, cy);
    canvas.drawPath(wingPath, crestPaint);
  }

  @override
  bool shouldRepaint(covariant _RoyalBannerPainter oldDelegate) => false;
}

// ==========================================
// ORNAMEN PERMATA BIRU (CRYSTAL EMBLEM)
// ==========================================
class _CrystalEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final goldPaint = Paint()..color = const Color(0xFFFFD54F);
    final starPath = Path()
      ..moveTo(cx, cy - 14)
      ..lineTo(cx + 10, cy)
      ..lineTo(cx, cy + 14)
      ..lineTo(cx - 10, cy)
      ..close();
    canvas.drawPath(starPath, goldPaint);

    final diamondPaint = Paint()..color = const Color(0xFF00E5FF);
    final diamondPath = Path()
      ..moveTo(cx, cy - 8)
      ..lineTo(cx + 6, cy)
      ..lineTo(cx, cy + 8)
      ..lineTo(cx - 6, cy)
      ..close();
    canvas.drawPath(diamondPath, diamondPaint);

    canvas.drawCircle(
      Offset(cx - 2, cy - 2),
      2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _CrystalEmblemPainter oldDelegate) => false;
}

// ==========================================
// GARIS ORNAMEN TIPIS HEADER
// ==========================================
class _OrnamentalDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final cx = size.width / 2;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          const Color(0xFFFFD54F).withValues(alpha: 0.9),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), linePaint);

    final diamond = Path()
      ..moveTo(cx, cy - 4.5)
      ..lineTo(cx + 4.5, cy)
      ..lineTo(cx, cy + 4.5)
      ..lineTo(cx - 4.5, cy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = const Color(0xFFFFD54F));
  }

  @override
  bool shouldRepaint(covariant _OrnamentalDividerPainter oldDelegate) => false;
}

// ==========================================
// PILAR BATU BERLUMUT (MOSSY PILLAR)
// ==========================================
class _MossyPillarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pillarPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF142436),
          Color(0xFF223A52),
          Color(0xFF0A1624),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final arch = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.7, 0)
      ..quadraticBezierTo(
          size.width * 0.95, size.height * 0.45, size.width * 0.45, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(arch, pillarPaint);

    final vinePaint = Paint()
      ..color = const Color(0xFF388E3C).withValues(alpha: 0.7);
    final rnd = Random(42);
    for (int i = 0; i < 28; i++) {
      final vx = rnd.nextDouble() * (size.width * 0.6);
      final vy = rnd.nextDouble() * size.height;
      final vr = 3.0 + rnd.nextDouble() * 5.0;
      canvas.drawCircle(Offset(vx, vy), vr, vinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MossyPillarPainter oldDelegate) => false;
}

// ==========================================
// BALUSTRADE BATU BALKON KERAJAAN
// ==========================================
class _StoneBalustradePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final railPaint = Paint()
      ..color = const Color(0xFF10253E).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 10), railPaint);

    const pillarWidth = 8.0;
    const spacing = 28.0;
    final numPillars = (size.width / spacing).ceil();

    final stonePaint = Paint()
      ..color = const Color(0xFF162D4A).withValues(alpha: 0.5);
    for (int i = 0; i < numPillars; i++) {
      final x = i * spacing;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 10, pillarWidth, size.height - 10),
          const Radius.circular(2),
        ),
        stonePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StoneBalustradePainter oldDelegate) => false;
}

// ==========================================
// FALLBACK LATAR BELAKANG KERAJAAN
// ==========================================
class _FantasyLandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0A1E3D),
          Color(0xFF173D68),
          Color(0xFF285E8C),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    final mountainPaint = Paint()..color = const Color(0xFF0E233E);
    final path = Path()
      ..moveTo(0, size.height * 0.65)
      ..lineTo(size.width * 0.35, size.height * 0.38)
      ..lineTo(size.width * 0.6, size.height * 0.52)
      ..lineTo(size.width * 0.85, size.height * 0.35)
      ..lineTo(size.width, size.height * 0.6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, mountainPaint);
  }

  @override
  bool shouldRepaint(covariant _FantasyLandscapePainter oldDelegate) => false;
}
