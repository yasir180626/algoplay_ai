import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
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

/// Model data karakter RPG untuk 6 slot
class _CharacterData {
  final String id;
  final String name;
  final String title;
  final String assetPath;
  final String audioSfx;
  final String description;
  final bool isLocked;
  final List<Map<String, dynamic>> skills;

  const _CharacterData({
    required this.id,
    required this.name,
    required this.title,
    required this.assetPath,
    required this.audioSfx,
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
  // Animasi Bergerak Wajib
  late final AnimationController _idleFloatController;
  late final AnimationController _portalRotateController;
  late final AnimationController _particleController;
  late final AnimationController _bannerSwingController;
  late final AnimationController _pulseGlowController;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<_Particle> _particles = [];
  final Random _rng = Random();

  int _currentIndex = 0;

  // Daftar 6 Karakter RPG
  final List<_CharacterData> _characters = [
    const _CharacterData(
      id: 'rookie_coder',
      name: 'Timo',
      title: 'Rookie Coder',
      assetPath: 'assets/characters/timo.glb',
      audioSfx: 'audio/sfx/character_male.mp3',
      description: 'Programmer muda dengan hoodie biru bersemangat tinggi memecahkan teka-teki logika.',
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
      assetPath: 'assets/characters/milo.glb',
      audioSfx: 'audio/sfx/character_female.mp3',
      description: 'Pakar penelusuran bug dan optimasi algoritma rekursif.',
      isLocked: false,
      skills: [
        {'type': 'xp', 'label': '+8% Debug Speed'},
        {'type': 'hp', 'label': '+15 HP'},
        {'type': 'slot', 'label': '+1 Memory Cache'},
      ],
    ),
    const _CharacterData(
      id: 'data_knight',
      name: 'Data Knight',
      title: 'Ksatria Struktur Data',
      assetPath: 'assets/characters/player_front.png',
      audioSfx: 'audio/sfx/character_male.mp3',
      description: 'Pertahanan tinggi dengan struktur pohon biner dan tumpukan.',
      isLocked: true,
      skills: [
        {'type': 'xp', 'label': '+10% Shield'},
        {'type': 'hp', 'label': '+25 HP'},
        {'type': 'slot', 'label': '+2 Database Slots'},
      ],
    ),
    const _CharacterData(
      id: 'syntax_sorceress',
      name: 'Syntax Sorceress',
      title: 'Penyihir Fungsi',
      assetPath: 'assets/characters/milo.glb',
      audioSfx: 'audio/sfx/character_female.mp3',
      description: 'Menguasai mantra lambda dan manipulasi array tingkat tinggi.',
      isLocked: true,
      skills: [
        {'type': 'xp', 'label': '+12% Mana Regen'},
        {'type': 'hp', 'label': '+20 HP'},
        {'type': 'slot', 'label': '+2 Stack Frames'},
      ],
    ),
    const _CharacterData(
      id: 'algo_paladin',
      name: 'Algo Paladin',
      title: 'Penjaga Algoritma',
      assetPath: 'assets/characters/timo.glb',
      audioSfx: 'audio/sfx/character_male.mp3',
      description: 'Ksatria suci pelindung runtime O(1) dan algoritma efisien.',
      isLocked: true,
      skills: [
        {'type': 'xp', 'label': '+15% XP Gain'},
        {'type': 'hp', 'label': '+35 HP'},
        {'type': 'slot', 'label': '+3 Array Slots'},
      ],
    ),
    const _CharacterData(
      id: 'binary_master',
      name: 'Binary Master',
      title: 'Legenda Kernel',
      assetPath: 'assets/characters/milo.glb',
      audioSfx: 'audio/sfx/character_female.mp3',
      description: 'Manipulator bitwise terkuat dengan pengetahuan mesin mutlak.',
      isLocked: true,
      skills: [
        {'type': 'xp', 'label': '+20% Critical Run'},
        {'type': 'hp', 'label': '+50 HP'},
        {'type': 'slot', 'label': '+4 Heap Slots'},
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
    // 1. Idle Floating Animation (naik-turun halus terus-menerus)
    _idleFloatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    // 2. Rotating Magic Portal (berputar halus tanpa henti)
    _portalRotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();

    // 3. Denyut Cahaya Portal (Pulse Glow)
    _pulseGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    // 4. Swinging Banners (berayun seolah tertiup angin)
    _bannerSwingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);

    // 5. Partikel Melayang Bergerak
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(() {
        for (final p in _particles) {
          p.update();
        }
      })..repeat();
  }

  void _initParticles() {
    _particles.clear();
    for (int i = 0; i < 35; i++) {
      _particles.add(_Particle(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        speedY: 0.0015 + _rng.nextDouble() * 0.0035,
        radius: 1.5 + _rng.nextDouble() * 2.8,
        color: _rng.nextBool()
            ? const Color(0xFF00E5FF) // Cyan
            : const Color(0xFFFFD54F), // Gold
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

  void _changeCharacter(int step) {
    setState(() {
      _currentIndex = (_currentIndex + step) % _characters.length;
      if (_currentIndex < 0) _currentIndex += _characters.length;
    });
    _playSound();
  }

  void _selectSlot(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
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
        volume: 0.7,
      );
    } catch (_) {}
  }

  Future<void> _confirmSelection() async {
    final current = _characters[_currentIndex];
    if (current.isLocked) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🔒 Karakter "${current.title}" masih terkunci! Selesaikan misi untuk membukanya.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFFE65100),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    _playSound();

    try {
      await saveSelectedCharacter(current.assetPath);
      if (!mounted) return;

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFFFFD700)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${current.title} berhasil dipilih sebagai karakter utama!',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF0D253F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFFFD700), width: 1.5),
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      // Kembali ke halaman sebelumnya sesuai spesifikasi
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) Navigator.maybePop(context);
      });
    } catch (e) {
      debugPrint('Error saving character: $e');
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

          // 2. PARTIKEL SIHIR MELAYANG (Interactive Magic Particles)
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) => CustomPaint(
              painter: _ParticlePainter(particles: _particles),
            ),
          ),

          // 3. BENDERA KERAJAAN BERAYUN DI KIRI & KANAN ATAS
          _buildSwingingBanner(isLeft: true),
          _buildSwingingBanner(isLeft: false),

          // 4. KONTEN UTAMA: HEADER, PANGGUNG KARAKTER, STATUS PANEL, SLOT BAR
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                // HEADER ATAS: "PILIH KARAKTER"
                _buildHeader(),

                // BAGIAN TENGAH (PANGGUNG KARAKTER & PANEL STATUS)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Ruang penyeimbang kiri (agar panggung tetap di tengah)
                        const SizedBox(width: 48),

                        // PANGGUNG KARAKTER UTAMA (TENGAH)
                        Expanded(
                          child: _buildCharacterStage(current),
                        ),

                        // PANEL STATUS KANAN ("Skill Awal")
                        _buildSkillPanel(current),
                      ],
                    ),
                  ),
                ),

                // BAR SLOT KARAKTER BAWAH (6 KOTAK + TOMBOL HOME)
                _buildBottomSlotBar(),
                const SizedBox(height: 10),
              ],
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
        // Aset gambar pemandangan utama dengan fallback painter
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

        // Efek kabut & gradasi atmosferik langit kerajaan
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.1,
              colors: [
                Colors.transparent,
                const Color(0xFF041226).withOpacity(0.35),
                const Color(0xFF020914).withOpacity(0.75),
              ],
            ),
          ),
        ),

        // Pilar batu berlumut di sisi kiri
        Positioned(
          left: 0,
          top: 0,
          bottom: 70,
          width: 90,
          child: CustomPaint(painter: _MossyPillarPainter()),
        ),

        // Balustrade / pagar batu balkon kerajaan di bagian bawah
        Positioned(
          left: 0,
          right: 0,
          bottom: 55,
          height: 60,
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
          // Gerakan pendulum berayun ditiup angin lembut (-0.035 s/d 0.035 radian)
          final angle = sin(_bannerSwingController.value * pi) * 0.038 * (isLeft ? 1 : -1);
          return Transform(
            alignment: isLeft ? Alignment.topLeft : Alignment.topRight,
            transform: Matrix4.identity()..rotateZ(angle),
            child: child,
          );
        },
        child: SizedBox(
          width: 68,
          height: 220,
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
  Widget _buildHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Judul Besar dengan Efek Glow
        Text(
          'PILIH KARAKTER',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
            color: Colors.white,
            shadows: [
              Shadow(
                color: const Color(0xFF00E5FF).withOpacity(0.9),
                blurRadius: 18,
              ),
              Shadow(
                color: const Color(0xFF00B0FF).withOpacity(0.6),
                blurRadius: 28,
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        // Subjudul
        Text(
          'Pilih karakter favoritmu untuk memulai petualangan',
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withOpacity(0.85),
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
        const SizedBox(height: 6),
        // Garis ornamen tipis bermahkota permata
        SizedBox(
          width: 320,
          height: 10,
          child: CustomPaint(painter: _OrnamentalDividerPainter()),
        ),
      ],
    );
  }

  // ==========================================
  // 4. PANGGUNG KARAKTER UTAMA (TENGAH)
  // ==========================================
  Widget _buildCharacterStage(_CharacterData current) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final charSize = (availableHeight * 0.70).clamp(150.0, 260.0);

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // A. LINGKARAN PORTAL SIHIR BERPUTAR & BERDENYUT DI BAWAH & BELAKANG
            Positioned(
              bottom: 22,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _portalRotateController,
                  _pulseGlowController,
                ]),
                builder: (context, _) {
                  final rotation = _portalRotateController.value * 2 * pi;
                  final pulse = 0.88 + _pulseGlowController.value * 0.24;
                  return Transform.scale(
                    scale: pulse,
                    child: SizedBox(
                      width: 250,
                      height: 110,
                      child: CustomPaint(
                        painter: _MagicPortalFloorPainter(rotationAngle: rotation),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Halo Aura Melingkar di Belakang Karakter
            Positioned(
              top: availableHeight * 0.08,
              child: AnimatedBuilder(
                animation: _pulseGlowController,
                builder: (context, _) {
                  final auraScale = 0.95 + _pulseGlowController.value * 0.12;
                  return Transform.scale(
                    scale: auraScale,
                    child: Container(
                      width: charSize * 1.05,
                      height: charSize * 1.05,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF00E5FF).withOpacity(0.35),
                            const Color(0xFF0091EA).withOpacity(0.12),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // B. KARAKTER UTAMA DENGAN IDLE FLOATING ANIMATION
            Positioned(
              top: availableHeight * 0.06,
              child: AnimatedBuilder(
                animation: _idleFloatController,
                builder: (context, child) {
                  // Floating breathing effect (naik-turun 7 piksel)
                  final dy = sin(_idleFloatController.value * pi) * 7.0;
                  return Transform.translate(
                    offset: Offset(0, -dy),
                    child: child,
                  );
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.08, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: SizedBox(
                    key: ValueKey(current.id),
                    height: charSize,
                    width: charSize * 0.85,
                    child: _buildCharacterVisual(current),
                  ),
                ),
              ),
            ),

            // C. TOMBOL NAVIGASI PANAH KIRI (<)
            Positioned(
              left: 10,
              child: _buildArrowButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => _changeCharacter(-1),
              ),
            ),

            // D. TOMBOL NAVIGASI PANAH KANAN (>)
            Positioned(
              right: 10,
              child: _buildArrowButton(
                icon: Icons.chevron_right_rounded,
                onTap: () => _changeCharacter(1),
              ),
            ),

            // E. PAPAN NAMA (NAMEPLATE) DI BAWAH KAKI KARAKTER
            Positioned(
              bottom: 4,
              child: _buildNameplate(current),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCharacterVisual(_CharacterData current) {
    return Image.asset(
      current.assetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        // Fallback visual avatar Rookie Coder dengan hoodie & ikon </>
        return CustomPaint(
          painter: _FallbackHeroAvatarPainter(),
        );
      },
    );
  }

  Widget _buildArrowButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF0C223E).withOpacity(0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFF00E5FF),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withOpacity(0.45),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 32,
        ),
      ),
    );
  }

  Widget _buildNameplate(_CharacterData current) {
    return Container(
      width: 230,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1C33).withOpacity(0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFFFD54F),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD54F).withOpacity(0.35),
            blurRadius: 10,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            current.name,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            current.title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64D2FF),
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 5. PANEL STATUS KANAN ("Skill Awal")
  // ==========================================
  Widget _buildSkillPanel(_CharacterData current) {
    return Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xE60A1D36),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4AF37), // Emas
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.18),
            blurRadius: 20,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.7),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ornamen Permata Biru di Bagian Atas Panel
          SizedBox(
            height: 28,
            child: Center(
              child: CustomPaint(
                size: const Size(36, 26),
                painter: _CrystalEmblemPainter(),
              ),
            ),
          ),

          // Header Judul: "Skill Awal"
          const Text(
            'Skill Awal',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 5),

          // Garis Ornamen Emas Tipis
          Container(
            height: 1.5,
            width: 140,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFFFD54F).withOpacity(0.85),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // DAFTAR ATRIBUT SKILL AWAL
          for (final skill in current.skills) ...[
            _buildSkillItem(
              type: skill['type'] as String,
              label: skill['label'] as String,
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),

          // TOMBOL AKSI UTAMA "Pilih" (Emas Gradasi)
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

    return Row(
      children: [
        // Ikon Bulat Biru Neon
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF041830),
            border: Border.all(
              color: const Color(0xFF00E5FF),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withOpacity(0.4),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: badgeText.isNotEmpty
                ? Text(
                    badgeText,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF00E5FF),
                    ),
                  )
                : Icon(
                    iconData,
                    color: const Color(0xFF00E5FF),
                    size: 16,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        // Label Atribut
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectActionButton(_CharacterData current) {
    final isLocked = current.isLocked;

    return _PressableScale(
      onTap: _confirmSelection,
      child: Container(
        width: double.infinity,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: isLocked
              ? const LinearGradient(
                  colors: [Color(0xFF455A64), Color(0xFF263238)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFE082),
                    Color(0xFFFFB300),
                    Color(0xFFFFA000),
                  ],
                ),
          border: Border.all(
            color: isLocked ? Colors.white30 : const Color(0xFFFFD54F),
            width: 1.5,
          ),
          boxShadow: [
            if (!isLocked)
              BoxShadow(
                color: const Color(0xFFFFB300).withOpacity(0.45),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Center(
          child: Text(
            isLocked ? 'Terkunci ðŸ”’' : 'Pilih',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: isLocked ? Colors.white60 : const Color(0xFF1B1202),
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 6. BAR SLOT KARAKTER BAWAH (6 KOTAK + HOME)
  // ==========================================
  Widget _buildBottomSlotBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Tombol Rumah (Home) di Pojok Kiri Bawah
          _buildHomeButton(),
          const SizedBox(width: 14),

          // 6 Kotak Slot Karakter Horizontal
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int i = 0; i < _characters.length; i++)
                  _buildSlotItem(index: i),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeButton() {
    return _PressableScale(
      onTap: () => Navigator.maybePop(context),
      child: Container(
        width: 44,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF0C2442).withOpacity(0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFF00E5FF),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withOpacity(0.35),
              blurRadius: 8,
            ),
          ],
        ),
        child: const Icon(
          Icons.home_rounded,
          color: Color(0xFF00E5FF),
          size: 26,
        ),
      ),
    );
  }

  Widget _buildSlotItem({required int index}) {
    final isSelected = index == _currentIndex;
    final char = _characters[index];

    return _PressableScale(
      onTap: () => _selectSlot(index),
      child: Container(
        width: 58,
        height: 60,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0D253F).withOpacity(0.95)
              : const Color(0xFF071426).withOpacity(0.85),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFFD700) // Emas Menyala
                : const Color(0xFF1E3A5F), // Biru Gelap
            width: isSelected ? 2.2 : 1.4,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: const Color(0xFFFFD700).withOpacity(0.5),
                blurRadius: 14,
                spreadRadius: 1.5,
              ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Siluet Pedang / Perisai Terkunci atau Ikon Karakter
            if (char.isLocked)
              Icon(
                Icons.security_rounded,
                color: Colors.white.withOpacity(0.18),
                size: 28,
              )
            else
              Padding(
                padding: const EdgeInsets.all(5.0),
                child: Image.asset(
                  char.assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.person_rounded,
                    color: isSelected
                        ? const Color(0xFFFFD700)
                        : const Color(0xFF00E5FF),
                    size: 26,
                  ),
                ),
              ),

            // Ornamen Sudut Emas untuk Slot yang Dipilih
            if (isSelected)
              Positioned(
                top: 2,
                left: 2,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFD700),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (isSelected)
              Positioned(
                bottom: 2,
                right: 2,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFD700),
                    shape: BoxShape.circle,
                  ),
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
        scale: _isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 100),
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
        ..color = p.color.withOpacity(p.opacity)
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

  _MagicPortalFloorPainter({required this.rotationAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Skala elips agar tampak perspektif isometrik (lebar horizontal, pipih vertikal)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, 0.42);

    // 1. Aura Cahaya Pusat (Radial Glow)
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.75),
          const Color(0xFF0091EA).withOpacity(0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 120))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(Offset.zero, 110, glowPaint);

    // 2. Cincin Luar Berputar (Outer Rune Ring)
    canvas.save();
    canvas.rotate(rotationAngle);
    final outerRingPaint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(Offset.zero, 105, outerRingPaint);

    // Titik-titik rune di sekeliling cincin
    final runeDotPaint = Paint()..color = const Color(0xFFFFD54F);
    for (int i = 0; i < 12; i++) {
      final angle = (i * 2 * pi) / 12;
      final px = cos(angle) * 105;
      final py = sin(angle) * 105;
      canvas.drawCircle(Offset(px, py), 3.5, runeDotPaint);
    }
    canvas.restore();

    // 3. Cincin Dalam Berputar Berlawanan Arah
    canvas.save();
    canvas.rotate(-rotationAngle * 1.4);
    final innerRingPaint = Paint()
      ..color = const Color(0xFF80D8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset.zero, 75, innerRingPaint);

    // Garis geometri bintang heksagram dalam portal
    final starPaint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.4)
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

    // 4. Gelombang Riak Cahaya Tengah
    final centerRipple = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(Offset.zero, 40, centerRipple);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MagicPortalFloorPainter oldDelegate) =>
      oldDelegate.rotationAngle != rotationAngle;
}

// ==========================================
// BENDERA KERAJAAN BIRU EMAS (ROYAL BANNER)
// ==========================================
class _RoyalBannerPainter extends CustomPainter {
  final bool isLeft;

  _RoyalBannerPainter({required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    // Tiang atas & spearhead emas
    final spearPaint = Paint()..color = const Color(0xFFFFD54F);
    final spearHead = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2 - 12, 16)
      ..lineTo(size.width / 2 + 12, 16)
      ..close();
    canvas.drawPath(spearHead, spearPaint);

    // Palang horizontal
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 16, size.width - 8, 8),
        const Radius.circular(3),
      ),
      spearPaint,
    );

    // Kain bendera menjuntai berujung lancip V
    final bannerPath = Path()
      ..moveTo(8, 24)
      ..lineTo(size.width - 8, 24)
      ..lineTo(size.width - 8, size.height - 30)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(8, size.height - 30)
      ..close();

    // Gradasi kain biru kerajaan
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

    // Bingkai emas bendera
    final borderPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawPath(bannerPath, borderPaint);

    // Lambang Lambang Pedang & Mahkota Kerajaan di Tengah Bendera
    final crestPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final cy = size.height * 0.42;
    final cx = size.width / 2;

    // Lingkaran emblem
    canvas.drawCircle(Offset(cx, cy), 16, crestPaint);

    // Pedang vertikal
    canvas.drawLine(Offset(cx, cy - 20), Offset(cx, cy + 20), crestPaint);
    canvas.drawLine(Offset(cx - 8, cy - 10), Offset(cx + 8, cy - 10), crestPaint);

    // Sayap pelindung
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

    // Sayap bintang emas
    final goldPaint = Paint()..color = const Color(0xFFFFD54F);
    final starPath = Path()
      ..moveTo(cx, cy - 14)
      ..lineTo(cx + 10, cy)
      ..lineTo(cx, cy + 14)
      ..lineTo(cx - 10, cy)
      ..close();
    canvas.drawPath(starPath, goldPaint);

    // Permata berlian biru-cyan bercahaya di tengah
    final diamondPaint = Paint()..color = const Color(0xFF00E5FF);
    final diamondPath = Path()
      ..moveTo(cx, cy - 8)
      ..lineTo(cx + 6, cy)
      ..lineTo(cx, cy + 8)
      ..lineTo(cx - 6, cy)
      ..close();
    canvas.drawPath(diamondPath, diamondPaint);

    // Titik kilau cahaya putih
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

    // Garis gradasi emas memudar di kedua ujung
    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          const Color(0xFFFFD54F).withOpacity(0.9),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), linePaint);

    // Berlian tengah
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

    // Lengkungan arch batu
    final arch = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.7, 0)
      ..quadraticBezierTo(size.width * 0.95, size.height * 0.45, size.width * 0.45, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(arch, pillarPaint);

    // Daun tanaman rambat & lumut hijau (vines)
    final vinePaint = Paint()..color = const Color(0xFF388E3C).withOpacity(0.7);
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
      ..color = const Color(0xFF10253E).withOpacity(0.65)
      ..style = PaintingStyle.fill;

    // Rel atas pagar batu
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 10), railPaint);

    // Pilar-pilar kecil pagar
    final pillarWidth = 8.0;
    final spacing = 28.0;
    final numPillars = (size.width / spacing).ceil();

    final stonePaint = Paint()..color = const Color(0xFF162D4A).withOpacity(0.5);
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
// FALLBACK AVATAR ROOKIE CODER
// ==========================================
class _FallbackHeroAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Kepala / Rambut coklat
    final hairPaint = Paint()..color = const Color(0xFF5D4037);
    canvas.drawCircle(Offset(cx, cy - 36), 34, hairPaint);

    // Wajah
    final skinPaint = Paint()..color = const Color(0xFFFFCC80);
    canvas.drawCircle(Offset(cx, cy - 30), 26, skinPaint);

    // Mata anime bersinar
    final eyePaint = Paint()..color = const Color(0xFF0D47A1);
    canvas.drawCircle(Offset(cx - 9, cy - 30), 4, eyePaint);
    canvas.drawCircle(Offset(cx + 9, cy - 30), 4, eyePaint);

    // Jaket Hoodie Biru Coder
    final hoodiePaint = Paint()..color = const Color(0xFF0077D6);
    final hoodiePath = Path()
      ..moveTo(cx - 38, cy + 50)
      ..lineTo(cx - 32, cy - 6)
      ..lineTo(cx + 32, cy - 6)
      ..lineTo(cx + 38, cy + 50)
      ..close();
    canvas.drawPath(hoodiePath, hoodiePaint);

    // Ikon Coding "</>" di dada hoodie
    final textPainter = TextPainter(
      text: const TextSpan(
        text: '</>',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(cx - textPainter.width / 2, cy + 12),
    );
  }

  @override
  bool shouldRepaint(covariant _FallbackHeroAvatarPainter oldDelegate) => false;
}

// ==========================================
// FALLBACK LATAR BELAKANG KERAJAAN
// ==========================================
class _FantasyLandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Langit senja magis kerajaan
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

    // Siluet gunung dan tebing kerajaan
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
