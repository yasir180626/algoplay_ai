// File: lib/screens/profile_screen.dart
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
 final String _playerName = 'Nadiah';
 final String _playerEmail = 'nadiah@example.com';
 final String _joinDate = '25 Okt 2026';
 final String _location = 'Jawa Timur No.32 Angola';
 final String _quote = '"Belajar hari ini,\njadi versi terbaik esok!"';
 final int _playerLevel = 5;
 final int _currentXp = 320;
 final int _maxXp = 500;
 final int _badgeCount = 6;
 final int _streakDays = 7;
 final int _totalPoints = 5042;
 final int _heroCount = 64;
 final int _emblemCount = 195;

 // State Karakter 3D Aktif
 String _selectedModelAsset = 'assets/characters/timo.glb';
 final AudioPlayer _audioPlayer = AudioPlayer();

 late final AnimationController _floatController;
 late final Animation<double> _floatAnimation;

 // List Badge untuk ditampilkan
 final List<Map<String, dynamic>> _badges = [
 {
 'name': 'Rank S-42',
 'icon': Icons.military_tech_rounded,
 'color': Color(0xFFFF6B6B),
 },
 {
 'name': 'Rank S-61',
 'icon': Icons.military_tech_rounded,
 'color': Color(0xFFFFA500),
 },
 {
 'name': 'Medal Mystical Glory',
 'icon': Icons.star_rounded,
 'color': Color(0xFFFFD700),
 },
 {
 'name': 'Juno MCL',
 'icon': Icons.shield_rounded,
 'color': Color(0xFF00D9FF),
 },
 {
 'name': 'The Lone Star',
 'icon': Icons.star_half_rounded,
 'color': Color(0xFFAB47BC),
 },
 {
 'name': 'Endless Variety',
 'icon': Icons.diamonds_rounded,
 'color': Color(0xFF29B6F6),
 },
 ];

 @override
 void initState() {
 super.initState();
 FullscreenHelper.enableFullscreen();
 loadSelectedEmo();
 _loadActiveCharacter();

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
 // 1. LATAR BELAKANG LANDSCAPE VIBRANT
 // =====================================================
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

 // Overlay Gelap Subtle
 Container(color: Colors.black.withValues(alpha: 0.08)),

 // =====================================================
 // 2. KONTEN UTAMA (Panel Kiri + Karakter Kanan)
 // =====================================================
 SafeArea(
 child: LayoutBuilder(
 builder: (context, constraints) {
 final height = constraints.maxHeight;
 final isShort = height < 380;

 return Stack(
 children: [
 // Layout: Kiri (Panel Profil) & Kanan (Karakter)
 Positioned.fill(
 child: Padding(
 padding: EdgeInsets.fromLTRB(
 16,
 isShort ? 48: 58,
 16,
 12,
 ),
 child: Row(
 crossAxisAlignment: CrossAxisAlignment.center,
 children: [
 // SISI KIRI: Panel Profil Transparan
 Expanded(
 flex: 5,
 child: SingleChildScrollView(
 physics: const BouncingScrollPhysics(),
 child: _buildProfilePanel(isShort),
 ),
 ),
 const SizedBox(width: 16),

 // SISI KANAN: Karakter 3D + EMO
 Expanded(
 flex: 5,
 child: _buildCharacterStage(isShort),
 ),
 ],
 ),
 ),
 ),

 // TOP LEFT: Tombol Kembali
 Positioned(
 left: 12,
 top: 8,
 child: _buildBackButton(context, isShort),
 ),

 // TOP RIGHT: Tombol Pengaturan
 Positioned(
 right: 12,
 top: 8,
 child: _buildSettingsButton(context, isShort),
 ),

 // BOTTOM LEFT: Tombol Home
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
 // PANEL PROFIL KIRI (Info + Stats + Badge)
 // ===========================================================
 Widget _buildProfilePanel(bool isShort) {
 return Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 mainAxisSize: MainAxisSize.min,
 children: [
 // Header: Nama + Level
 Row(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Container(
 width: isShort ? 56: 68,
 height: isShort ? 56: 68,
 decoration: BoxDecoration(
 shape: BoxShape.circle,
 border: Border.all(
 color: const Color(0xFF00D9FF),
 width: 2.5,
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.3),
 blurRadius: 12,
 spreadRadius: 2,
 ),
 ],
 ),
 child: ClipOval(
 child: Image.asset(
 'assets/images/characters/milo.png',
 fit: BoxFit.cover,
 errorBuilder: (_, __, ___) =>
 const Icon(Icons.person, color: Colors.white, size: 32),
 ),
 ),
 ),
 const SizedBox(width: 14),
 Expanded(
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Text(
 _playerName,
 style: TextStyle(
 color: Colors.white,
 fontSize: isShort ? 20: 26,
 fontWeight: FontWeight.w900,
 letterSpacing: 0.5,
 ),
 ),
 const SizedBox(height: 2),
 Text(
 _location,
 style: TextStyle(
 color: Colors.white60,
 fontSize: isShort ? 10: 11.5,
 ),
 ),
 const SizedBox(height: 6),
 Container(
 padding:
 const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
 decoration: BoxDecoration(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.15),
 borderRadius: BorderRadius.circular(8),
 border: Border.all(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.5),
 ),
 ),
 child: Text(
 'Level $_playerLevel',
 style: const TextStyle(
 color: Color(0xFF00D9FF),
 fontWeight: FontWeight.w700,
 fontSize: 11,
 ),
 ),
 ),
 ],
 ),
 ),
 ],
 ),

 SizedBox(height: isShort ? 14: 18),

 // Progress XP Bar
 Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Row(
 mainAxisAlignment: MainAxisAlignment.spaceBetween,
 children: [
 Text(
 'Experience',
 style: TextStyle(
 color: Colors.white,
 fontWeight: FontWeight.w600,
 fontSize: isShort ? 11: 12,
 ),
 ),
 Text(
 '$_currentXp / $_maxXp',
 style: TextStyle(
 color: const Color(0xFF00D9FF),
 fontWeight: FontWeight.bold,
 fontSize: isShort ? 10: 11,
 ),
 ),
 ],
 ),
 const SizedBox(height: 6),
 ClipRRect(
 borderRadius: BorderRadius.circular(12),
 child: LinearProgressIndicator(
 value: (_currentXp / _maxXp).clamp(0.0, 1.0),
 minHeight: 8,
 backgroundColor: const Color(0xFF0D2543).withValues(alpha: 0.8),
 valueColor: const AlwaysStoppedAnimation<Color>(
 Color(0xFF00D9FF),
 ),
 ),
 ),
 ],
 ),

 SizedBox(height: isShort ? 14: 18),

 // Quote Motivasi
 Container(
 padding: const EdgeInsets.all(10),
 decoration: BoxDecoration(
 color: const Color(0xFF08182B).withValues(alpha: 0.5),
 borderRadius: BorderRadius.circular(10),
 border: Border.all(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.2),
 ),
 ),
 child: Text(
 _quote,
 style: TextStyle(
 color: Colors.white.withValues(alpha: 0.9),
 fontSize: isShort ? 11: 12.5,
 fontStyle: FontStyle.italic,
 height: 1.4,
 ),
 ),
 ),

 SizedBox(height: isShort ? 14: 18),

 // Stat Cards (Hero, Emblem, Points)
 Row(
 children: [
 Expanded(
 child: _buildStatCard(
 icon: Icons.person_rounded,
 value: '$_heroCount',
 label: 'Hero',
 color: const Color(0xFF29B6F6),
 isShort: isShort,
 ),
 ),
 const SizedBox(width: 10),
 Expanded(
 child: _buildStatCard(
 icon: Icons.shield_rounded,
 value: '$_emblemCount',
 label: 'Emblem',
 color: const Color(0xFFAB47BC),
 isShort: isShort,
 ),
 ),
 const SizedBox(width: 10),
 Expanded(
 child: _buildStatCard(
 icon: Icons.stars_rounded,
 value: '$_totalPoints',
 label: 'Points',
 color: const Color(0xFFFFD54F),
 isShort: isShort,
 ),
 ),
 ],
 ),

 SizedBox(height: isShort ? 14: 18),

 // Badge Showcase
 Text(
 'Penghargaan Terbaru',
 style: TextStyle(
 color: Colors.white,
 fontWeight: FontWeight.bold,
 fontSize: isShort ? 12: 13.5,
 letterSpacing: 0.3,
 ),
 ),
 const SizedBox(height: 8),
 Wrap(
 spacing: 8,
 runSpacing: 8,
 children: _badges.map((badge) {
 return Container(
 width: 50,
 height: 50,
 decoration: BoxDecoration(
 shape: BoxShape.circle,
 color: (badge['color'] as Color).withValues(alpha: 0.15),
 border: Border.all(
 color: (badge['color'] as Color).withValues(alpha: 0.5),
 width: 1.5,
 ),
 boxShadow: [
 BoxShadow(
 color: (badge['color'] as Color).withValues(alpha: 0.2),
 blurRadius: 8,
 ),
 ],
 ),
 child: Tooltip(
 message: badge['name'] as String,
 child: Icon(
 badge['icon'] as IconData,
 color: badge['color'] as Color,
 size: 24,
 ),
 ),
 );
 }).toList(),
 ),

 SizedBox(height: isShort ? 12: 16),

 // Tombol Edit Profil
 SizedBox(
 width: double.infinity,
 height: isShort ? 38: 44,
 child: Container(
 decoration: BoxDecoration(
 borderRadius: BorderRadius.circular(14),
 gradient: const LinearGradient(
 begin: Alignment.topLeft,
 end: Alignment.bottomRight,
 colors: [Color(0xFF00D9FF), Color(0xFF0288D1)],
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.4),
 blurRadius: 12,
 offset: const Offset(0, 4),
 ),
 ],
 ),
 child: ElevatedButton.icon(
 onPressed: () => _showEditNameDialog(context),
 icon: const Icon(
 Icons.edit_rounded,
 size: 18,
 color: Colors.white,
 ),
 label: const Text(
 'Edit Profil',
 style: TextStyle(
 color: Colors.white,
 fontWeight: FontWeight.bold,
 fontSize: 13,
 letterSpacing: 0.3,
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
 );
 }

 // ===========================================================
 // STAGE KARAKTER (Kanan): 3D Model + EMO
 // ===========================================================
 Widget _buildCharacterStage(bool isShort) {
 final charHeight = isShort ? 240.0: 320.0;
 final charWidth = charHeight * 0.75;

 return Stack(
 alignment: Alignment.bottomCenter,
 clipBehavior: Clip.none,
 children: [
 // Efek Cahaya Aura di Lantai
 Positioned(
 bottom: 20,
 child: Container(
 width: isShort ? 180: 240,
 height: isShort ? 35: 50,
 decoration: BoxDecoration(
 borderRadius: BorderRadius.circular(100),
 gradient: RadialGradient(
 colors: [
 const Color(0xFF00D9FF).withValues(alpha: 0.5),
 const Color(0xFF00D9FF).withValues(alpha: 0.1),
 ],
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.6),
 blurRadius: 40,
 spreadRadius: 12,
 ),
 ],
 ),
 ),
 ),

 // Karakter 3D Utama
 Positioned(
 bottom: 30,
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
 cameraTarget: '0m 1m 0m',
 cameraOrbit: '0deg 80deg 2.8m',
 minCameraOrbit: 'auto 80deg 2.8m',
 maxCameraOrbit: 'auto 80deg 2.8m',
 backgroundColor: Colors.transparent,
 ),
 ),
 ),
 ),

 // EMO AI Melayang di Atas
 Positioned(
 right: isShort ? 20: 30,
 top: isShort ? 10: 20,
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
 color: emoColor.withValues(alpha: 0.5),
 blurRadius: 20,
 spreadRadius: 3,
 ),
 ],
 ),
 child: Image.asset(
 emoPath,
 height: isShort ? 65: 90,
 fit: BoxFit.contain,
 errorBuilder: (_, __, ___) => Icon(
 Icons.smart_toy_rounded,
 size: isShort ? 55: 75,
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
 // HELPER: Stat Card Mini
 // ===========================================================
 Widget _buildStatCard({
 required IconData icon,
 required String value,
 required String label,
 required Color color,
 required bool isShort,
 }) {
 return Container(
 padding: EdgeInsets.symmetric(
 vertical: isShort ? 10: 12,
 horizontal: 8,
 ),
 decoration: BoxDecoration(
 color: color.withValues(alpha: 0.1),
 borderRadius: BorderRadius.circular(14),
 border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
 boxShadow: [
 BoxShadow(
 color: color.withValues(alpha: 0.15),
 blurRadius: 10,
 ),
 ],
 ),
 child: Column(
 mainAxisAlignment: MainAxisAlignment.center,
 children: [
 Icon(icon, color: color, size: isShort ? 22: 26),
 const SizedBox(height: 4),
 Text(
 value,
 style: TextStyle(
 color: Colors.white,
 fontWeight: FontWeight.w900,
 fontSize: isShort ? 13: 14,
 ),
 ),
 const SizedBox(height: 2),
 Text(
 label,
 style: TextStyle(
 color: Colors.white60,
 fontSize: isShort ? 9: 10,
 fontWeight: FontWeight.w500,
 ),
 ),
 ],
 ),
 );
 }

 // ===========================================================
 // NAVIGASI BUTTONS
 // ===========================================================
 Widget _buildBackButton(BuildContext context, bool isShort) {
 return InkWell(
 borderRadius: BorderRadius.circular(20),
 onTap: () => Navigator.maybePop(context),
 child: Container(
 padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
 decoration: BoxDecoration(
 color: const Color(0xFF08213B).withValues(alpha: 0.9),
 borderRadius: BorderRadius.circular(20),
 border: Border.all(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.5),
 width: 1.5,
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.15),
 blurRadius: 8,
 ),
 ],
 ),
 child: Row(
 mainAxisSize: MainAxisSize.min,
 children: [
 const Icon(Icons.arrow_back_ios_new_rounded,
 color: Colors.white, size: 14),
 const SizedBox(width: 6),
 Text(
 'Profil',
 style: TextStyle(
 color: Colors.white,
 fontWeight: FontWeight.bold,
 fontSize: isShort ? 12: 13,
 letterSpacing: 0.3,
 ),
 ),
 ],
 ),
 ),
 );
 }

 Widget _buildSettingsButton(BuildContext context, bool isShort) {
 return Container(
 width: isShort ? 38: 44,
 height: isShort ? 38: 44,
 decoration: BoxDecoration(
 shape: BoxShape.circle,
 color: const Color(0xFF08213B).withValues(alpha: 0.9),
 border: Border.all(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.5),
 width: 1.5,
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.2),
 blurRadius: 10,
 ),
 ],
 ),
 child: IconButton(
 padding: EdgeInsets.zero,
 icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
 onPressed: () {
 ScaffoldMessenger.of(context).showSnackBar(
 const SnackBar(
 content: Text('Pengaturan sedang dikembangkan.'),
 duration: Duration(milliseconds: 1500),
 ),
 );
 },
 ),
 );
 }

 Widget _buildHomeButton(BuildContext context, bool isShort) {
 return Container(
 width: isShort ? 44: 50,
 height: isShort ? 44: 50,
 decoration: BoxDecoration(
 shape: BoxShape.circle,
 color: const Color(0xFF08213B).withValues(alpha: 0.9),
 border: Border.all(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.6),
 width: 2,
 ),
 boxShadow: [
 BoxShadow(
 color: const Color(0xFF00D9FF).withValues(alpha: 0.35),
 blurRadius: 14,
 spreadRadius: 1,
 ),
 ],
 ),
 child: IconButton(
 padding: EdgeInsets.zero,
 icon: const Icon(Icons.home_rounded, color: Colors.white, size: 24),
 onPressed: () => Navigator.maybePop(context),
 ),
 );
 }

 void _showEditNameDialog(BuildContext context) {
 ScaffoldMessenger.of(context).showSnackBar(
 const SnackBar(
 content: Text('Fitur Edit Profil diaktifkan.'),
 duration: Duration(milliseconds: 1500),
 ),
 );
 }
}