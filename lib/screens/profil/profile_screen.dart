import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../services/character_state.dart';
import '../../utils/fullscreen_helper.dart';
import '../ai tutor/emo_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  // Data Profil Pemain
  final String _playerName = 'Milo';
  final String _playerEmail = 'milo@example.com';
  final String _joinDate = '25 Okt 2026';
  final String _quote = '“Belajar hari ini,\njadi versi terbaik esok!”';
  final int _playerLevel = 5;
  final int _currentXp = 320;
  final int _maxXp = 500;
  final int _badgeCount = 3;
  final int _streakDays = 7;

  // State Karakter 3D Aktif
  String _selectedModelAsset = 'assets/characters/timo.glb';
  final AudioPlayer _audioPlayer = AudioPlayer();

  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    loadSelectedEmo();
    _loadActiveCharacter();

    // Animasi Robot Emo Melayang (Naik-Turun Halus)
    _floatController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadActiveCharacter() async {
    final activeName = await CharacterStateService.load(forceRefresh: true);
    final resolvedAsset = CharacterStateService.modelAssetFor(activeName);
    if (mounted) {
      setState(() {
        _selectedModelAsset = resolvedAsset;
      });
    }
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1526),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // =====================================================
          // 1. LATAR BELAKANG 16:9 LANDSCAPE
          // =====================================================
          Image.asset(
            'assets/backgrounds/bg_profil.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF071426), Color(0xFF0D2545)],
                ),
              ),
            ),
          ),

          // Overlay Gelap Mulus
          Container(color: Colors.black.withValues(alpha: 0.15)),

          // =====================================================
          // 2. KONTEN UTAMA
          // =====================================================
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final height = constraints.maxHeight;
                final isShort = height < 380;

                return Stack(
                  children: [
                    // Layout Utama: Kiri (Karakter) & Kanan (Panel Kartu)
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          isShort ? 48 : 58,
                          16,
                          12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // SISI KIRI: Karakter 3D & Robot EMO
                            Expanded(
                              flex: 5,
                              child: _buildCharacterStage(isShort),
                            ),
                            const SizedBox(width: 16),

                            // SISI KANAN: Kartu Transparan Profil
                            Expanded(
                              flex: 6,
                              child: Center(
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: _buildProfileCard(isShort),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // TOP LEFT: Tombol Kembali (< Profil)
                    Positioned(
                      left: 12,
                      top: 8,
                      child: _buildBackButton(context, isShort),
                    ),

                    // TOP RIGHT: Tombol Settings (⚙)
                    Positioned(
                      right: 12,
                      top: 8,
                      child: _buildSettingsButton(context, isShort),
                    ),

                    // BOTTOM LEFT: Tombol Home (🏠)
                    Positioned(
                      left: 12,
                      bottom: 8,
                      child: _buildHomeButton(context, isShort),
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
  // WIDGET STAGE KARAKTER (Karakter 3D + Emo AI)
  // ===========================================================
  Widget _buildCharacterStage(bool isShort) {
    final charHeight = isShort ? 230.0 : 295.0;
    final charWidth = charHeight * 0.78;

    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        // Efek Lingkaran Sihir Biru Melayang di Lantai Balkon
        Positioned(
          bottom: 12,
          child: Container(
            width: isShort ? 160 : 200,
            height: isShort ? 30 : 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00D9FF).withValues(alpha: 0.45),
                  blurRadius: 35,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),
        ),

        // Karakter Utama 3D Menapak di Podium Balkon
        Positioned(
          bottom: 18,
          child: SizedBox(
            width: charWidth,
            height: charHeight,
            child: Listener(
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
                cameraTarget: '0m 0.9m 0m',
                cameraOrbit: '0deg 85deg 2.5m',
                minCameraOrbit: 'auto 85deg 2.5m',
                maxCameraOrbit: 'auto 85deg 2.5m',
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ),

        // EMO AI Melayang di Atas Bahu Kiri
        Positioned(
          left: isShort ? 20 : 35,
          top: isShort ? 15 : 25,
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
                final emoPath =
                    emo?['imageAsset'] as String? ??
                    'assets/characters/emo_robot.png';
                final emoColor =
                    (emo?['color'] as Color?) ?? const Color(0xFF00D9FF);

                return Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: emoColor.withValues(alpha: 0.35),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    emoPath,
                    height: isShort ? 55 : 75,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.smart_toy_rounded,
                      size: isShort ? 45 : 60,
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
  }

  // ===========================================================
  // WIDGET KARTU TRANSPARAN PROFIL (Glassmorphism)
  // ===========================================================
  Widget _buildProfileCard(bool isShort) {
    return Container(
      padding: EdgeInsets.all(isShort ? 14 : 18),
      decoration: BoxDecoration(
        color: const Color(0xFF0C2340).withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF00D9FF).withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: Avatar, Nama, Level & Progress XP
          Row(
            children: [
              Container(
                width: isShort ? 50 : 60,
                height: isShort ? 50 : 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF00D9FF), width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/characters/milo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.person, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _playerName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isShort ? 18 : 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Level $_playerLevel',
                          style: TextStyle(
                            color: const Color(0xFF00D9FF),
                            fontWeight: FontWeight.w700,
                            fontSize: isShort ? 11 : 12,
                          ),
                        ),
                        Text(
                          '$_currentXp / $_maxXp XP',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: isShort ? 10 : 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (_currentXp / _maxXp).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: const Color(0xFF143254),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF00D9FF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: isShort ? 8 : 12),

          // Quote Motivasi
          Text(
            _quote,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: isShort ? 10.5 : 12,
              fontStyle: FontStyle.italic,
              height: 1.3,
            ),
          ),

          SizedBox(height: isShort ? 10 : 14),

          // Tiga Kotak Statistik (XP, Badge, Streak)
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFFFFD54F),
                  value: '$_currentXp',
                  label: 'XP',
                  isShort: isShort,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatItem(
                  icon: Icons.workspace_premium_rounded,
                  iconColor: const Color(0xFFAB47BC),
                  value: '$_badgeCount',
                  label: 'Badge',
                  isShort: isShort,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatItem(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFFF7043),
                  value: '$_streakDays',
                  label: 'Streak',
                  isShort: isShort,
                ),
              ),
            ],
          ),

          SizedBox(height: isShort ? 12 : 16),

          // Sub-Judul Informasi Akun
          const Text(
            'Informasi Akun',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),

          // Item Informasi Akun
          _buildInfoRow(
            Icons.person_outline_rounded,
            'Nama',
            _playerName,
            isShort,
          ),
          _buildInfoRow(Icons.email_outlined, 'Email', _playerEmail, isShort),
          _buildInfoRow(
            Icons.calendar_today_outlined,
            'Bergabung',
            _joinDate,
            isShort,
          ),

          SizedBox(height: isShort ? 12 : 16),

          // Tombol Edit Profil
          SizedBox(
            width: double.infinity,
            height: isShort ? 36 : 42,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  colors: [Color(0xFF29B6F6), Color(0xFF0288D1)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0288D1).withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () => _showEditNameDialog(context),
                icon: const Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                label: const Text(
                  'Edit Profil',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget Item Statistik
  Widget _buildStatItem({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required bool isShort,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: isShort ? 6 : 8, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF08182B).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: isShort ? 20 : 24),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: isShort ? 12 : 13,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: isShort ? 8.5 : 9.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper Widget Baris Informasi
  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    bool isShort,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF00D9FF).withValues(alpha: 0.8),
                size: 15,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: isShort ? 11 : 12,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: isShort ? 11 : 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Divider(color: Colors.white10, height: 1),
        ],
      ),
    );
  }

  // ===========================================================
  // NAVIGASI TOMBOL (Back, Settings, Home)
  // ===========================================================
  Widget _buildBackButton(BuildContext context, bool isShort) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.maybePop(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF08213B).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF00D9FF).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              'Profil',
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
      width: isShort ? 34 : 38,
      height: isShort ? 34 : 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF08213B).withValues(alpha: 0.85),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 18),
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pengaturan sedang dikembangkan.')),
          );
        },
      ),
    );
  }

  Widget _buildHomeButton(BuildContext context, bool isShort) {
    return Container(
      width: isShort ? 38 : 44,
      height: isShort ? 38 : 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF08213B).withValues(alpha: 0.9),
        border: Border.all(
          color: const Color(0xFF00D9FF).withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D9FF).withValues(alpha: 0.25),
            blurRadius: 12,
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.home_rounded, color: Colors.white, size: 22),
        onPressed: () => Navigator.maybePop(context),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur Edit Profil diaktifkan.')),
    );
  }
}