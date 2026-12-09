import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/mission_model.dart';
import '../../services/progress_service.dart';
import '../../widgets/virtual_joystick.dart';
import '../character/character_screen.dart';
import '../ai tutor/emo_state.dart';

class WorldMapScreen extends StatefulWidget {
  const WorldMapScreen({super.key});

  @override
  State<WorldMapScreen> createState() => _WorldMapScreenState();
}

class _WorldMapScreenState extends State<WorldMapScreen>
    with TickerProviderStateMixin {
  // Posisi Karakter Utama (X, Y) di layar
  Offset _playerPosition = const Offset(120, 220);
  // Posisi EMO AI Follower
  Offset _emoPosition = const Offset(80, 180);

  // Arah Gerak dari Joystick
  Offset _moveDirection = Offset.zero;
  Timer? _gameLoopTimer;

  // Modul Animasi EMO Melayang
  late final AnimationController _emoFloatController;
  late final Animation<double> _emoFloatAnim;

  // Node Misi di World 1 (Dasar Pemrograman)
  final List<MissionModel> _worldMissions = [
    const MissionModel(
      id: 'w1_m1',
      title: 'Level 1: Petualangan Pertama',
      description: 'Pahami sintaks dasar dan perintah output pertama programmu.',
      learningSummary: 'Perintah print() digunakan untuk menampilkan teks ke layar.',
      type: ChallengeType.quiz,
      xpReward: 50,
      mapPosition: Offset(150, 220),
    ),
    const MissionModel(
      id: 'w1_m2',
      title: 'Level 2: Mengenal Variabel',
      description: 'Bantu EMO menyusun kontainer penyimpanan data.',
      learningSummary: 'Variabel adalah wadah untuk menyimpan nilai (String, int, bool).',
      type: ChallengeType.codePuzzle,
      xpReward: 75,
      mapPosition: Offset(340, 160),
      requiredMissionId: 'w1_m1',
    ),
    const MissionModel(
      id: 'w1_m3',
      title: 'Level 3: Operasi Data',
      description: 'Temukan kesalahan perhitungan logika pada gerbang ruang.',
      learningSummary: 'Operator aritmatika (+, -, *, /) memproses nilai variabel.',
      type: ChallengeType.bugHunter,
      xpReward: 100,
      mapPosition: Offset(520, 240),
      requiredMissionId: 'w1_m2',
    ),
  ];

  MissionModel? _nearMission;
  String _emoSpeechBubble = 'Halo! Gunakan analog di kiri untuk menjelajah!';

  @override
  void initState() {
    super.initState();
    ProgressService.init();

    // Loop Pergerakan Karakter (60 FPS Game Engine Loop)
    _gameLoopTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      _updateGameStep();
    });

    _emoFloatController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _emoFloatAnim = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _emoFloatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _gameLoopTimer?.cancel();
    _emoFloatController.dispose();
    super.dispose();
  }

  void _updateGameStep() {
    if (_moveDirection == Offset.zero) return;

    setState(() {
      // 1. Perbarui Posisi Karakter Utama (Kecepatan = 3.5 pixel/frame)
      final speed = 3.5;
      final newX = (_playerPosition.dx + _moveDirection.dx * speed)
          .clamp(50.0, 720.0);
      final newY = (_playerPosition.dy + _moveDirection.dy * speed)
          .clamp(80.0, 320.0);
      _playerPosition = Offset(newX, newY);

      // 2. Interpolasi Halus (Lerp) Pergerakan EMO AI mengikuti pemain
      final targetEmoPos = Offset(_playerPosition.dx - 45, _playerPosition.dy - 35);
      _emoPosition = Offset.lerp(_emoPosition, targetEmoPos, 0.08)!;

      // 3. Deteksi Kedekatan Karakter dengan Node Misi (Radius = 45px)
      _checkMissionProximity();
    });
  }

  void _checkMissionProximity() {
    MissionModel? detected;
    for (final mission in _worldMissions) {
      final distance = (mission.mapPosition - _playerPosition).distance;
      if (distance < 45.0) {
        detected = mission;
        break;
      }
    }

    if (detected != _nearMission) {
      _nearMission = detected;
      if (_nearMission != null) {
        final isUnlocked = _isMissionUnlocked(_nearMission!);
        _emoSpeechBubble = isUnlocked
            ? 'Lokasi "${_nearMission!.title}" ditemukan! Tekan tombol AKSI!'
            : 'Gerbang ini masih terkunci! Selesaikan misi sebelumnya dahulu.';
      } else {
        _emoSpeechBubble = 'Ikuti jalan setapak untuk menemukan tantangan berikutnya!';
      }
    }
  }

  bool _isMissionUnlocked(MissionModel mission) {
    if (mission.requiredMissionId.isEmpty) return true;
    return ProgressService.isMissionCompleted(mission.requiredMissionId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. LATAR BELAKANG PETA PETUALANGAN (WORLD MAP)
          Image.asset(
            'assets/backgrounds/map_back.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: const Color(0xFF071426)),
          ),

          // 2. LAYER NODE MISI / GERBANG PETUALANGAN
          ..._worldMissions.map((mission) => _buildMissionNode(mission)),

          // 3. LAYER EMITTER LINGKARAN SIHIR ALAS KARAKTER
          Positioned(
            left: _playerPosition.dx - 25,
            top: _playerPosition.dy + 35,
            child: Container(
              width: 50,
              height: 14,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00D9FF).withOpacity(0.4),
                    blurRadius: 15,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),

          // 4. KARAKTER UTAMA (PLAYER)
          Positioned(
            left: _playerPosition.dx - 30,
            top: _playerPosition.dy - 40,
            child: ValueListenableBuilder<String?>(
              valueListenable: selectedCharacterAsset,
              builder: (context, asset, _) {
                final playerPath = asset ?? 'assets/images/characters/milo.png';
                return Image.asset(
                  playerPath,
                  height: 80,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.person_pin_rounded,
                    size: 60,
                    color: Colors.cyanAccent,
                  ),
                );
              },
            ),
          ),

          // 5. EMO AI COMPANION (FOLLOWING WITH LERP)
          Positioned(
            left: _emoPosition.dx,
            top: _emoPosition.dy,
            child: AnimatedBuilder(
              animation: _emoFloatAnim,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _emoFloatAnim.value),
                  child: child,
                );
              },
              child: ValueListenableBuilder<Map<String, dynamic>?>(
                valueListenable: selectedEmoCharacter,
                builder: (context, emo, _) {
                  final emoPath = emo?['imageAsset'] as String? ??
                      'assets/images/characters/emo_robot.png';
                  return Image.asset(
                    emoPath,
                    height: 42,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.smart_toy_rounded,
                      color: Color(0xFF00D9FF),
                      size: 36,
                    ),
                  );
                },
              ),
            ),
          ),

          // 6. HUD DIALOGUE SPEECH BUBBLE EMO AI
          Positioned(
            left: 80,
            top: 50,
            right: 80,
            child: _buildEmoDialogueOverlay(),
          ),

          // 7. HUD TOP BAR (XP, LEVEL, USER PROFILES)
          Positioned(
            left: 12,
            top: 8,
            right: 12,
            child: _buildHudTopBar(context),
          ),

          // 8. CONTROLLER JOYSTICK VIRTUAL (BOTTOM-LEFT)
          Positioned(
            left: 24,
            bottom: 20,
            child: VirtualJoystick(
              onDirectionChanged: (dir) {
                _moveDirection = dir;
              },
            ),
          ),

          // 9. TOMBOL AKSI INTERAKSI MISI (BOTTOM-RIGHT)
          if (_nearMission != null)
            Positioned(
              right: 24,
              bottom: 24,
              child: _buildInteractionButton(),
            ),
        ],
      ),
    );
  }

  Widget _buildMissionNode(MissionModel mission) {
    final isUnlocked = _isMissionUnlocked(mission);
    final isDone = ProgressService.isMissionCompleted(mission.id);

    return Positioned(
      left: mission.mapPosition.dx - 24,
      top: mission.mapPosition.dy - 24,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone
                  ? const Color(0xFF35D07F).withOpacity(0.85)
                  : isUnlocked
                      ? const Color(0xFF00D9FF).withOpacity(0.85)
                      : Colors.black.withOpacity(0.65),
              border: Border.all(
                color: isDone
                    ? Colors.white
                    : isUnlocked
                        ? const Color(0xFF00D9FF)
                        : Colors.white24,
                width: 2,
              ),
              boxShadow: [
                if (isUnlocked)
                  BoxShadow(
                    color: isDone
                        ? const Color(0xFF35D07F)
                        : const Color(0xFF00D9FF),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Icon(
              isDone
                  ? Icons.check_rounded
                  : isUnlocked
                      ? Icons.flag_rounded
                      : Icons.lock_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              mission.title.split(':').first,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmoDialogueOverlay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0C2340).withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF00D9FF).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.forum_rounded, color: Color(0xFF00D9FF), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _emoSpeechBubble,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHudTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF08213B).withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF00D9FF).withOpacity(0.5)),
            ),
            child: const Row(
              children: [
                Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text('Menu Utama', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        ValueListenableBuilder<int>(
          valueListenable: ProgressService.totalXpNotifier,
          builder: (context, xp, _) {
            return ValueListenableBuilder<int>(
              valueListenable: ProgressService.userLevelNotifier,
              builder: (context, lvl, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF08213B).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'LVL $lvl • $xp XP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildInteractionButton() {
    final isUnlocked = _isMissionUnlocked(_nearMission!);

    return ElevatedButton.icon(
      onPressed: isUnlocked ? () => _startMissionModal(_nearMission!) : null,
      icon: Icon(isUnlocked ? Icons.play_arrow_rounded : Icons.lock_rounded),
      label: Text(isUnlocked ? 'MASUK MISI' : 'TERKUNCI'),
      style: ElevatedButton.styleFrom(
        backgroundColor: isUnlocked ? const Color(0xFF00D9FF) : Colors.grey,
        foregroundColor: const Color(0xFF071426),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }

  void _startMissionModal(MissionModel mission) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0C2340),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: const Color(0xFF00D9FF), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    mission.title,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD54F).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '+${mission.xpReward} XP',
                      style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(mission.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF08182B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_rounded, color: Color(0xFF00D9FF), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ringkasan EMO: ${mission.learningSummary}',
                        style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 11.5, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    // Integrasi Klaim Misi & XP Safe Execution
                    _executeChallenge(mission);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D9FF),
                    foregroundColor: const Color(0xFF071426),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('MULAI TANTANGAN', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _executeChallenge(MissionModel mission) async {
    // Simulasi Penyelasaian Misi & Proteksi Klaim XP ganda
    final success = await ProgressService.completeMission(
      missionId: mission.id,
      xpReward: mission.xpReward,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Selamat! Misi ${mission.title} selesai (+${mission.xpReward} XP)!'
              : 'Misi telah selesai sebelumnya. Membuka ulang tantangan.',
        ),
        backgroundColor: success ? const Color(0xFF35D07F) : const Color(0xFF08213B),
      ),
    );

    setState(() {}); // Refresh node World Map
  }
}