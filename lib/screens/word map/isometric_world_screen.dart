import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../../game/algoplay_game.dart';
import '../../models/mission_model.dart';
import '../../widgets/virtual_joystick.dart';
import '../../services/progress_service.dart';
import '../../utils/fullscreen_helper.dart';
import '../../widgets/mini_map_widget.dart';
import '../../widgets/full_map_dialog.dart';
import '../adventure/challenge_screen.dart';

class IsometricWorldScreen extends StatefulWidget {
  const IsometricWorldScreen({super.key});

  @override
  State<IsometricWorldScreen> createState() => _IsometricWorldScreenState();
}

class _IsometricWorldScreenState extends State<IsometricWorldScreen> {
  late final AlgoPlayIsometricGame _game;
  MissionModel? _activeNearMission;

  double _sfxVolume = 0.8;
  double _bgmVolume = 0.7;
  double _joystickSensitivity = 1.0;

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    ProgressService.init();

    _game = AlgoPlayIsometricGame(
      onMissionProximityChanged: (mission) {
        setState(() {
          _activeNearMission = mission;
        });
      },
      onPlayerFell: () {
        _showGameOverDialog();
      },
    );
  }

  /// Modal Pengaturan Game LENGKAP
  void _openSettingsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D1B2A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.settings_rounded, color: Colors.cyanAccent),
                            SizedBox(width: 8),
                            Text('PENGATURAN GAME', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white70),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24),

                    // 1. Sensitivitas Joystick
                    Text('Sensitivitas Joystick (${_joystickSensitivity.toStringAsFixed(1)}x)', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    Slider(
                      value: _joystickSensitivity,
                      min: 0.5,
                      max: 2.0,
                      activeColor: Colors.cyanAccent,
                      onChanged: (val) {
                        setModalState(() => _joystickSensitivity = val);
                        setState(() {
                          _game.joystickSensitivity = val;
                        });
                      },
                    ),

                    // 2. Volume Efek Suara (SFX)
                    Text('Volume Efek Suara (SFX): ${(_sfxVolume * 100).toInt()}%', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    Slider(
                      value: _sfxVolume,
                      min: 0.0,
                      max: 1.0,
                      activeColor: Colors.yellowAccent,
                      onChanged: (val) => setModalState(() => _sfxVolume = val),
                    ),

                    // 3. Volume Musik Latar (BGM)
                    Text('Volume Musik (BGM): ${(_bgmVolume * 100).toInt()}%', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    Slider(
                      value: _bgmVolume,
                      min: 0.0,
                      max: 1.0,
                      activeColor: Colors.greenAccent,
                      onChanged: (val) => setModalState(() => _bgmVolume = val),
                    ),

                    const Divider(color: Colors.white24),

                    // 4. Pengaturan Tampilan Map & Kamera RPG
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Mode Kamera:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ActionChip(
                          avatar: Icon(
                            _game.followPlayer ? Icons.center_focus_strong_rounded : Icons.map_rounded,
                            color: Colors.black,
                            size: 16,
                          ),
                          label: Text(
                            _game.followPlayer ? 'Ikuti Karakter (RPG)' : 'Peta Penuh (Overview)',
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          backgroundColor: const Color(0xFFFFD54F),
                          onPressed: () {
                            setModalState(() {
                              _game.setCameraMode(
                                follow: !_game.followPlayer,
                                zoom: !_game.followPlayer ? 1.68 : 1.0,
                              );
                            });
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Zoom Kamera (${_game.cameraZoom.toStringAsFixed(2)}x)', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    Slider(
                      value: _game.cameraZoom,
                      min: 1.0,
                      max: 2.2,
                      divisions: 12,
                      activeColor: const Color(0xFF00D9FF),
                      onChanged: (val) {
                        setModalState(() {
                          _game.setCameraMode(zoom: val);
                        });
                        setState(() {});
                      },
                    ),

                    const SizedBox(height: 10),

                    // Tombol Buka Peta Besar (Full Map)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.explore_rounded, color: Color(0xFFFFD54F)),
                        label: const Text('BUKA PETA BESAR (FULL MAP)', style: TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFFD54F), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _openFullMapDialog();
                        },
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 5. Tombol Keluar Ke Menu Utama
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.exit_to_app_rounded, color: Colors.white),
                        label: const Text('KELUAR KE MENU UTAMA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(context); // Tutup modal
                          Navigator.pop(context); // Kembali ke Menu Utama
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Dialog Game Over saat Karakter Jatuh Ke Jurang
  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0D1B2A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.redAccent, width: 2)),
        title: const Center(
          child: Text('💀 KARAKTER JATUH!', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        content: const Text(
          'Hati-hati! Karaktermu terpeleset ke jurang karena melenceng dari jalan dan jembatan.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actionsAlignment: MainAxisAlignment.spaceAround,
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _game.respawnPlayer(); // Reset Karakter
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFD54F)),
            child: const Text('COBA LAGI', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38)),
            child: const Text('MENU UTAMA', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Menampilkan Peta Penuh (Full Map Dialog)
  Future<void> _openFullMapDialog() async {
    _game.pauseEngine();
    await FullMapDialog.show(
      context,
      playerPosition: _game.playerPositionNotifier.value,
      missions: _game.worldMissions,
    );
    if (mounted) {
      _game.resumeEngine();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final miniMapWidth =
        (screenSize.width * 0.22).clamp(112.0, 152.0).toDouble();
    final hudRight = miniMapWidth + 24;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget(game: _game),

          // 1. HUD TOP BAR (Kiri: Pengaturan & Mode Kamera, Kanan: XP & Level)
          Positioned(
            left: 12,
            top: 10,
            right: hudRight,
            child: _buildTopHud(context),
          ),

          // 2. MINI MAP DI POJOK KANAN ATAS
          Positioned(
            top: 10,
            right: 12,
            child: MiniMapWidget(
              playerPositionNotifier: _game.playerPositionNotifier,
              cameraRectNotifier: _game.cameraRectNotifier,
              missionPositions:
                  _game.worldMissions.map((m) => m.mapPosition).toList(),
              onTap: _openFullMapDialog,
              width: miniMapWidth,
              height: miniMapWidth * 9 / 16,
            ),
          ),

          // 3. EMO DIALOGUE (Tampil proporsional di bawah top HUD)
          Positioned(
            left: 50,
            top: 56,
            right: hudRight,
            child: _buildEmoDialogueBubble(),
          ),

          // 4. JOYSTICK
          Positioned(
            left: 24,
            bottom: 24,
            child: VirtualJoystick(
              onDirectionChanged: (direction) {
                _game.onJoystickMove(direction);
              },
            ),
          ),

          // 5. TOMBOL MASUK MISI
          if (_activeNearMission != null)
            Positioned(
              right: 24,
              bottom: 28,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChallengeScreen(mission: _activeNearMission!),
                    ),
                  ).then((val) {
                    if (val == true) setState(() {});
                  });
                },
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 28),
                label: Text('MASUK ${_activeNearMission!.title.toUpperCase()}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD54F),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopHud(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Tombol Pengaturan & Mode Kamera di Kiri Atas
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: _openSettingsModal,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF08213B).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00D9FF).withOpacity(0.5)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.settings_rounded, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text('Pengaturan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Tombol Cepat Peta Penuh / Ikuti Karakter
            InkWell(
              onTap: () {
                setState(() {
                  _game.setCameraMode(follow: !_game.followPlayer);
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF08213B).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _game.followPlayer ? const Color(0xFF00D9FF) : const Color(0xFFFFD54F),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _game.followPlayer ? Icons.center_focus_strong_rounded : Icons.map_rounded,
                      color: _game.followPlayer ? const Color(0xFF00D9FF) : const Color(0xFFFFD54F),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _game.followPlayer ? 'Kamera: Ikuti' : 'Kamera: Penuh',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Indicator XP & Level
        ValueListenableBuilder<int>(
          valueListenable: ProgressService.totalXpNotifier,
          builder: (context, xp, _) {
            return ValueListenableBuilder<int>(
              valueListenable: ProgressService.userLevelNotifier,
              builder: (context, lvl, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF08213B).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 18),
                      const SizedBox(width: 6),
                      Text('LVL $lvl • $xp XP', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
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

  Widget _buildEmoDialogueBubble() {
    final text = _activeNearMission != null
        ? 'EMO: "Kamu sudah dekat dengan batu ${_activeNearMission!.title}! Tekan tombol Masuk Misi."'
        : 'EMO: "Hati-hati! Seberangi jurang lewat jembatan agar tidak terpeleset jatuh!"';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0C2340).withOpacity(0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF00D9FF).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.smart_toy_rounded, color: Color(0xFF00D9FF), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}