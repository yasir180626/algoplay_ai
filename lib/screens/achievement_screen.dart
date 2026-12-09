import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../utils/fullscreen_helper.dart';

class AchievementScreen extends StatefulWidget {
  const AchievementScreen({super.key});

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen>
    with TickerProviderStateMixin {
  // Palet Warna RPG Fantasi
  static const Color bgDark = Color(0xFF060F1E);
  static const Color panelGlass = Color(0xD90D1F38);
  static const Color cyanNeon = Color(0xFF00E5FF);
  static const Color goldLight = Color(0xFFFFD54F);
  static const Color goldAccent = Color(0xFFFFB300);
  static const Color emeraldGreen = Color(0xFF00E676);
  static const Color purpleMystic = Color(0xFFB388FF);

  // Animasi Controller
  late final AnimationController _entranceController;
  late final AnimationController _progressBarController;
  late final AnimationController _trophyPulseController;
  late final AnimationController _shimmerController;
  late final AnimationController _particleController;

  late final Animation<double> _progressAnimation;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<_AchievementParticle> _particles = [];
  final Random _rng = Random();

  // Struktur Data Lengkap Prestasi
  static const List<Map<String, dynamic>> achievements = [
    {
      'id': 'first_steps',
      'title': 'First Steps',
      'description': 'Selesaikan level pertamamu.',
      'detail': 'Langkah awal seorang penjelajah kode! Menyelesaikan stage pertama di dunia AlgoPlay.',
      'icon': Icons.flag_rounded,
      'unlocked': true,
      'progress': 1.0,
      'reward': '+100 XP',
      'color': goldLight,
      'unlockedDate': '12 Okt 2026',
      'requirement': 'Selesaikan Level 1 di World Map.',
    },
    {
      'id': 'code_explorer',
      'title': 'Code Explorer',
      'description': 'Jelajahi dunia Beginner Forest.',
      'detail': 'Berhasil menjelajahi seluruh area peta Beginner Forest dan berinteraksi dengan EMO.',
      'icon': Icons.forest_rounded,
      'unlocked': true,
      'progress': 1.0,
      'reward': '+50 XP',
      'color': emeraldGreen,
      'unlockedDate': '15 Okt 2026',
      'requirement': 'Buka seluruh waypoint di Beginner Forest.',
    },
    {
      'id': 'bug_hunter',
      'title': 'Bug Hunter',
      'description': 'Selesaikan 5 tantangan debugging.',
      'detail': 'Menemukan dan memperbaiki 5 error sintaks serta bug logika pada puzzle pemrograman.',
      'icon': Icons.bug_report_rounded,
      'unlocked': false,
      'progress': 0.4,
      'reward': '+150 XP',
      'color': cyanNeon,
      'unlockedDate': null,
      'requirement': 'Selesaikan 2 dari 5 tantangan debugging (Progres: 40%).',
    },
    {
      'id': 'perfect_coder',
      'title': 'Perfect Coder',
      'description': 'Selesaikan level tanpa kesalahan.',
      'detail': 'Menyusun urutan balok kode sempurna pada percobaan pertama tanpa melakukan kompilasi ulang yang gagal.',
      'icon': Icons.workspace_premium_rounded,
      'unlocked': false,
      'progress': 0.0,
      'reward': '+200 XP',
      'color': goldLight,
      'unlockedDate': null,
      'requirement': 'Capai akurasi 100% pada stage boss.',
    },
    {
      'id': 'streak_master',
      'title': 'Streak Master',
      'description': 'Belajar selama 7 hari berturut-turut.',
      'detail': 'Disiplin adalah kunci penguasaan algoritma! Pertahankan kehadiran belajar harian bersama EMO.',
      'icon': Icons.local_fire_department_rounded,
      'unlocked': false,
      'progress': 0.29,
      'reward': '+250 XP',
      'color': purpleMystic,
      'unlockedDate': null,
      'requirement': 'Belajar 2 dari 7 hari berturut-turut (Progres: 29%).',
    },
    {
      'id': 'algorithm_master',
      'title': 'Algorithm Master',
      'description': 'Kuasai seluruh tantangan algoritma.',
      'detail': 'Pencapaian tertinggi seorang Grandmaster AlgoPlay. Menguasai Sorting, Search, dan Rekursi.',
      'icon': Icons.psychology_rounded,
      'unlocked': false,
      'progress': 0.0,
      'reward': '+300 XP',
      'color': purpleMystic,
      'unlockedDate': null,
      'requirement': 'Selesaikan semua misi algoritma tingkat lanjut.',
    },
  ];

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    _initAnimations();
    _initParticles();
  }

  void _initAnimations() {
    // 1. Staggered Card Entrance Animation
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    // 2. Animated Progress Bar (0% ke Target)
    _progressBarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressAnimation = CurvedAnimation(
      parent: _progressBarController,
      curve: Curves.easeOutCubic,
    );
    _progressBarController.forward();

    // 3. Trophy Glow Pulse Animation (terus-menerus)
    _trophyPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    // 4. Shimmer Sweep Animation (berulang berkala untuk kartu Unlocked)
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    // 5. Partikel Melayang Latar Belakang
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
    for (int i = 0; i < 36; i++) {
      _particles.add(_AchievementParticle(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        speedY: 0.0012 + _rng.nextDouble() * 0.003,
        radius: 1.5 + _rng.nextDouble() * 2.8,
        color: _rng.nextBool() ? cyanNeon : goldLight,
        opacity: 0.2 + _rng.nextDouble() * 0.65,
        swingOffset: _rng.nextDouble() * 2 * pi,
      ));
    }
  }

  void _playClickSound() {
    try {
      _audioPlayer.stop();
      _audioPlayer.play(
        AssetSource('audio/sfx/character_male.mp3'),
        volume: 0.5,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _progressBarController.dispose();
    _trophyPulseController.dispose();
    _shimmerController.dispose();
    _particleController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unlockedCount = achievements.where((i) => i['unlocked'] == true).length;
    final totalProgress = unlockedCount / achievements.length;

    return Scaffold(
      backgroundColor: bgDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. LATAR BELAKANG FANTASI + KABUT GRADASI
          _buildBackground(),

          // 2. PARTIKEL CAHAYA EMAS & CYAN (Glow Particles)
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) => CustomPaint(
              painter: _ParticleLayerPainter(particles: _particles),
            ),
          ),

          // 3. KONTEN UTAMA DENGAN SCROLL HALUS
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isShort = constraints.maxHeight < 380;

                return Column(
                  children: [
                    // HEADER ATAS & XP BADGE
                    _buildHeader(context, isShort: isShort),

                    // KONTEN PENCAPAIAN
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          6,
                          16,
                          isShort ? 12 : 20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // BANNER PROGRESS UTAMA (Glassmorphism & Animated Bar)
                            _buildProgressBanner(
                              unlockedCount: unlockedCount,
                              targetProgress: totalProgress,
                              isShort: isShort,
                            ),
                            SizedBox(height: isShort ? 12 : 18),

                            // JUDUL SEKSI
                            Row(
                              children: [
                                const Icon(
                                  Icons.military_tech_rounded,
                                  color: goldLight,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'YOUR ACHIEVEMENTS',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isShort ? 15 : 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                    shadows: [
                                      Shadow(
                                        color: cyanNeon.withOpacity(0.6),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Terus belajar untuk membuka semua lencana petualanganmu!',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: isShort ? 11 : 12,
                              ),
                            ),
                            SizedBox(height: isShort ? 10 : 14),

                            // GRID KARTU PENCAPAIAN (Staggered Entrance Animation)
                            _buildAchievementGrid(isShort: isShort),
                          ],
                        ),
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
  // 1. LATAR BELAKANG VISUAL FANTASI & OVERLAY
  // ==========================================
  Widget _buildBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gambar Pemandangan Kastil / Kerajaan Fantasi
        Image.asset(
          'assets/backgrounds/05_main_menu.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'assets/backgrounds/03_title_screen.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF041226),
                    Color(0xFF0A1C35),
                    Color(0xFF020712),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Lapisan Gelap Gradasi Semi-Transparan (Meningkatkan Kontras & Keterbacaan)
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF040B18).withOpacity(0.82),
                const Color(0xFF081428).withOpacity(0.88),
                const Color(0xFF020610).withOpacity(0.95),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 2. HEADER & TOTAL XP BADGE
  // ==========================================
  Widget _buildHeader(BuildContext context, {required bool isShort}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isShort ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192E).withOpacity(0.88),
        border: const Border(
          bottom: BorderSide(
            color: Color(0x3300E5FF),
            width: 1.2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Tombol Kembali Kapsul Kaca Neon
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                _playClickSound();
                Navigator.maybePop(context);
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF102744).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cyanNeon.withOpacity(0.7),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: cyanNeon.withOpacity(0.25),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: isShort ? 18 : 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Kembali',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isShort ? 11 : 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Judul Utama dengan Cahaya Halus
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ACHIEVEMENTS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isShort ? 17 : 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    shadows: [
                      Shadow(
                        color: cyanNeon.withOpacity(0.8),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
                Text(
                  'Koleksi pencapaian petualanganmu',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: isShort ? 10.5 : 11.5,
                  ),
                ),
              ],
            ),
          ),

          // Lencana Total XP Berkepala Emas
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isShort ? 10 : 14,
              vertical: isShort ? 5 : 7,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2E2207), Color(0xFF191304)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: goldLight,
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: goldLight.withOpacity(0.4),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.stars_rounded,
                  color: goldLight,
                  size: 20,
                ),
                const SizedBox(width: 6),
                const Text(
                  '120',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'XP',
                  style: TextStyle(
                    color: goldLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 3. BANNER PROGRESS UTAMA (GLASSMORPHISM)
  // ==========================================
  Widget _buildProgressBanner({
    required int unlockedCount,
    required double targetProgress,
    required bool isShort,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isShort ? 12 : 16),
      decoration: BoxDecoration(
        color: panelGlass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cyanNeon.withOpacity(0.55),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: cyanNeon.withOpacity(0.18),
            blurRadius: 20,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Ikon Piala Emas Berdenyut (Trophy Pulse Glow)
          AnimatedBuilder(
            animation: _trophyPulseController,
            builder: (context, child) {
              final scale = 0.94 + _trophyPulseController.value * 0.12;
              final glowAlpha = 0.35 + _trophyPulseController.value * 0.45;

              return Transform.scale(
                scale: scale,
                child: Container(
                  width: isShort ? 48 : 58,
                  height: isShort ? 48 : 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF3E2C05), Color(0xFF140E02)],
                    ),
                    border: Border.all(
                      color: goldLight,
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: goldLight.withOpacity(glowAlpha),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: goldLight,
                    size: isShort ? 26 : 34,
                  ),
                ),
              );
            },
          ),
          SizedBox(width: isShort ? 12 : 16),

          // Teks & Progress Bar Bergerak (Animated Fill)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Achievement Progress',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isShort ? 13.5 : 15.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    // Persentase Animasi
                    AnimatedBuilder(
                      animation: _progressAnimation,
                      builder: (context, _) {
                        final animatedVal = (targetProgress * _progressAnimation.value * 100).round();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: goldLight.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: goldLight.withOpacity(0.5)),
                          ),
                          child: Text(
                            '$animatedVal% Selesai',
                            style: TextStyle(
                              color: goldLight,
                              fontSize: isShort ? 11 : 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '$unlockedCount dari ${achievements.length} pencapaian terbuka',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: isShort ? 11 : 12,
                  ),
                ),
                SizedBox(height: isShort ? 8 : 10),

                // Bar Animasi Gradasi Emas-Cyan
                AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, _) {
                    final currentFill = targetProgress * _progressAnimation.value;

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: isShort ? 8 : 10,
                        color: const Color(0xFF0B1728),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: currentFill.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  cyanNeon,
                                  goldLight,
                                  goldAccent,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: goldLight.withOpacity(0.6),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 4. GRID KARTU DENGAN STAGGERED ENTRANCE
  // ==========================================
  Widget _buildAchievementGrid({required bool isShort}) {
    return LayoutBuilder(
      builder: (context, gridConstraints) {
        final totalWidth = gridConstraints.maxWidth;
        // Layar lanskap / tablet: 3 kolom, layar kecil: 2 kolom
        final columns = totalWidth >= 640 ? 3 : 2;
        const spacing = 12.0;
        final cardWidth = (totalWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (int i = 0; i < achievements.length; i++)
              SizedBox(
                width: cardWidth,
                child: _buildStaggeredCard(
                  item: achievements[i],
                  index: i,
                  isShort: isShort,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStaggeredCard({
    required Map<String, dynamic> item,
    required int index,
    required bool isShort,
  }) {
    // Interval staggered untuk setiap kartu
    final start = (index * 0.10).clamp(0.0, 0.7);
    final end = (start + 0.35).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutBack),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, (1 - animation.value) * 36),
          child: Opacity(
            opacity: animation.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: _InteractiveBounceCard(
        onTap: () {
          _playClickSound();
          _showDetailDialog(item);
        },
        child: _buildAchievementCardContent(item, isShort: isShort),
      ),
    );
  }

  // ==========================================
  // TAMPILAN ISI KARTU ACHIEVEMENT
  // ==========================================
  Widget _buildAchievementCardContent(
    Map<String, dynamic> item, {
    required bool isShort,
  }) {
    final unlocked = item['unlocked'] as bool;
    final color = item['color'] as Color;
    final progress = item['progress'] as double;

    return Container(
      padding: EdgeInsets.all(isShort ? 11 : 14),
      decoration: BoxDecoration(
        color: unlocked
            ? const Color(0xE60F223D)
            : const Color(0xB30A1526),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked ? color : Colors.white12,
          width: unlocked ? 1.8 : 1.2,
        ),
        boxShadow: [
          if (unlocked)
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          BoxShadow(
            color: Colors.black.withOpacity(0.55),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Efek Shimmer Sweep (Kilau Cahaya Melintas untuk Kartu Terbuka)
          if (unlocked)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _shimmerController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _ShimmerSweepPainter(
                      progress: _shimmerController.value,
                      shimmerColor: color.withOpacity(0.18),
                    ),
                  );
                },
              ),
            ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Baris Ikon & Lencana Status
              Row(
                children: [
                  Container(
                    width: isShort ? 40 : 46,
                    height: isShort ? 40 : 46,
                    decoration: BoxDecoration(
                      color: unlocked
                          ? color.withOpacity(0.16)
                          : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: unlocked ? color : Colors.white24,
                        width: 1.5,
                      ),
                      boxShadow: [
                        if (unlocked)
                          BoxShadow(
                            color: color.withOpacity(0.3),
                            blurRadius: 8,
                          ),
                      ],
                    ),
                    child: Icon(
                      unlocked
                          ? item['icon'] as IconData
                          : Icons.lock_rounded,
                      color: unlocked ? color : Colors.white30,
                      size: isShort ? 22 : 26,
                    ),
                  ),
                  const Spacer(),
                  // Centang Neon untuk UNLOCKED atau Gembok untuk LOCKED
                  if (unlocked)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.18),
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 1.4),
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: color,
                        size: 14,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline_rounded, color: Colors.white38, size: 11),
                          SizedBox(width: 3),
                          Text(
                            'LOCKED',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              SizedBox(height: isShort ? 8 : 11),

              // Judul Prestasi
              Text(
                item['title'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: unlocked ? Colors.white : Colors.white60,
                  fontSize: isShort ? 13.5 : 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),

              // Deskripsi
              Text(
                item['description'] as String,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: isShort ? 10.5 : 11.5,
                  height: 1.3,
                ),
              ),
              SizedBox(height: isShort ? 10 : 12),

              // Hadiah XP & Status Label
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: goldLight,
                    size: 16,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    item['reward'] as String,
                    style: TextStyle(
                      color: goldLight,
                      fontWeight: FontWeight.w900,
                      fontSize: isShort ? 11 : 12,
                    ),
                  ),
                  const Spacer(),
                  if (unlocked)
                    Text(
                      'UNLOCKED',
                      style: TextStyle(
                        color: color,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                ],
              ),

              // Mini Animated Progress Bar untuk Kartu LOCKED
              if (!unlocked) ...[
                SizedBox(height: isShort ? 6 : 8),
                AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, _) {
                    final currentFill = progress * _progressAnimation.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            height: 5,
                            color: const Color(0xFF091424),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: currentFill.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cyanNeon,
                                  boxShadow: [
                                    BoxShadow(
                                      color: cyanNeon.withOpacity(0.5),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          progress > 0
                              ? '${(progress * 100).round()}% progres'
                              : 'Belum dimulai',
                          style: TextStyle(
                            color: progress > 0 ? cyanNeon.withOpacity(0.8) : Colors.white30,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 5. DIALOG DETAIL ACHIEVEMENT INTERAKTIF
  // ==========================================
  void _showDetailDialog(Map<String, dynamic> item) {
    final unlocked = item['unlocked'] as bool;
    final color = item['color'] as Color;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (dialogContext) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 380,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF0B192E),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: unlocked ? color : Colors.white24,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (unlocked ? color : cyanNeon).withOpacity(0.25),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Lencana Besar
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: unlocked ? color.withOpacity(0.16) : Colors.white10,
                      border: Border.all(
                        color: unlocked ? color : Colors.white24,
                        width: 2.5,
                      ),
                      boxShadow: [
                        if (unlocked)
                          BoxShadow(
                            color: color.withOpacity(0.4),
                            blurRadius: 16,
                          ),
                      ],
                    ),
                    child: Icon(
                      unlocked ? item['icon'] as IconData : Icons.lock_rounded,
                      color: unlocked ? color : Colors.white30,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Judul
                  Text(
                    item['title'] as String,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [
                        if (unlocked)
                          Shadow(
                            color: color.withOpacity(0.7),
                            blurRadius: 10,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: unlocked ? color.withOpacity(0.15) : Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: unlocked ? color : Colors.white24,
                      ),
                    ),
                    child: Text(
                      unlocked ? 'TERBUKA (UNLOCKED)' : 'TERKUNCI (LOCKED)',
                      style: TextStyle(
                        color: unlocked ? color : Colors.white54,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Deskripsi Detail
                  Text(
                    item['detail'] as String,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Syarat Membuka / Tanggal Terbuka
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF071222),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unlocked ? 'Waktu Terbuka:' : 'Cara Membuka:',
                          style: TextStyle(
                            color: unlocked ? color : goldLight,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? (item['unlockedDate'] as String? ?? 'Baru saja')
                              : (item['requirement'] as String),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Hadiah XP & Tombol Tutup
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: goldLight.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: goldLight.withOpacity(0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bolt_rounded, color: goldLight, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              item['reward'] as String,
                              style: const TextStyle(
                                color: goldLight,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () {
                          _playClickSound();
                          Navigator.pop(dialogContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: const Color(0xFF061426),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ==========================================
// WIDGET KARTU INTERAKTIF MEMANTUL (SCALE BOUNCE)
// ==========================================
class _InteractiveBounceCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _InteractiveBounceCard({
    required this.child,
    required this.onTap,
  });

  @override
  State<_InteractiveBounceCard> createState() => _InteractiveBounceCardState();
}

class _InteractiveBounceCardState extends State<_InteractiveBounceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ==========================================
// SHIMMER SWEEP PAINTER (KILAUAN CAHAYA MELINTAS)
// ==========================================
class _ShimmerSweepPainter extends CustomPainter {
  final double progress;
  final Color shimmerColor;

  _ShimmerSweepPainter({
    required this.progress,
    required this.shimmerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Garis diagonal cahaya melintas dari kiri ke kanan
    final sweepWidth = size.width * 0.45;
    final startX = (size.width + sweepWidth * 2) * progress - sweepWidth * 2;

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          shimmerColor,
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(
        Rect.fromLTWH(startX, 0, sweepWidth, size.height),
      );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(16),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ShimmerSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ==========================================
// PARTIKEL CAHAYA LATAR BELAKANG
// ==========================================
class _AchievementParticle {
  double x;
  double y;
  double speedY;
  double radius;
  Color color;
  double opacity;
  double swingOffset;

  _AchievementParticle({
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
    swingOffset += 0.035;
    x += sin(swingOffset) * 0.0005;
    if (y < -0.05) {
      y = 1.05;
      x = Random().nextDouble();
    }
  }
}

class _ParticleLayerPainter extends CustomPainter {
  final List<_AchievementParticle> particles;

  _ParticleLayerPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final pos = Offset(p.x * size.width, p.y * size.height);
      final paint = Paint()
        ..color = p.color.withOpacity(p.opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.radius * 0.7);
      canvas.drawCircle(pos, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleLayerPainter oldDelegate) => true;
}
