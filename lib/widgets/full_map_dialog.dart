import 'dart:math';
import 'package:flutter/material.dart';
import '../models/mission_model.dart';
import '../services/progress_service.dart';
import 'mini_map_widget.dart';

/// Modal Peta Besar (Full Map) RPG interaktif AlgoPlay
class FullMapDialog extends StatefulWidget {
  final Vector2Wrapper playerPosition;
  final List<MissionModel> missions;
  final Offset goalPosition;

  const FullMapDialog({
    super.key,
    required this.playerPosition,
    required this.missions,
    this.goalPosition = const Offset(1050, 200),
  });

  /// Helper untuk membuka FullMapDialog secara mudah
  static Future<void> show(
    BuildContext context, {
    required Vector2Wrapper playerPosition,
    required List<MissionModel> missions,
    Offset goalPosition = const Offset(1050, 200),
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (_) => FullMapDialog(
        playerPosition: playerPosition,
        missions: missions,
        goalPosition: goalPosition,
      ),
    );
  }

  @override
  State<FullMapDialog> createState() => _FullMapDialogState();
}

class _FullMapDialogState extends State<FullMapDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  static const double _worldW = 1280.0;
  static const double _worldH = 720.0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isShort = screenSize.height < 380;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Container(
        width: min(screenSize.width * 0.92, 780.0),
        height: min(screenSize.height * 0.92, 420.0),
        decoration: BoxDecoration(
          color: const Color(0xF2071322),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF00D9FF).withOpacity(0.85),
            width: 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00D9FF).withOpacity(0.3),
              blurRadius: 24,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.8),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // ==========================================
            // 1. HEADER PETA RPG
            // ==========================================
            _buildHeader(context, isShort),

            // ==========================================
            // 2. KONTEN PETA UTAMA (MAP BACK CANVAS)
            // ==========================================
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isShort ? 10 : 16,
                  vertical: 4,
                ),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _worldW / _worldH, // 16:9
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFFFD54F).withOpacity(0.6),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.5),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final w = constraints.maxWidth;
                            final h = constraints.maxHeight;

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                // Background Gambar Peta
                                Image.asset(
                                  'assets/backgrounds/map_back.png',
                                  fit: BoxFit.fill,
                                ),

                                // Custom Paint untuk Jalur Perjalanan & Marker
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _FullMapCanvasPainter(
                                        playerPos: widget.playerPosition,
                                        missions: widget.missions
                                            .map((m) => m.mapPosition)
                                            .toList(),
                                        goal: widget.goalPosition,
                                        pulse: _pulseController.value,
                                      ),
                                    );
                                  },
                                ),

                                // Marker misi mengikuti daftar level aktif.
                                ...widget.missions.indexed.map(
                                  (entry) => _buildMissionPin(
                                    w,
                                    h,
                                    entry.$2,
                                    entry.$1,
                                  ),
                                ),

                                // Label Kastil Akhir (Goal)
                                _buildGoalPin(w, h),

                                // Pin Beacon Lokasi Pemain Saat Ini
                                _buildPlayerPin(w, h),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ==========================================
            // 3. FOOTER STATUS BAR & LEGENDA
            // ==========================================
            _buildFooter(context, isShort),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isShort) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isShort ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1F38).withOpacity(0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF00D9FF).withOpacity(0.3),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD54F).withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
            ),
            child: const Icon(
              Icons.explore_rounded,
              color: Color(0xFFFFD54F),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PETA DUNIA • BEGINNER FOREST',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: isShort ? 13 : 14.5,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  widget.missions.isEmpty
                      ? 'World 1 • Peta petualangan'
                      : 'World 1 • ${widget.missions.first.title}',
                  style: TextStyle(
                    color: const Color(0xFF00D9FF),
                    fontWeight: FontWeight.w600,
                    fontSize: isShort ? 9.5 : 10.5,
                  ),
                ),
              ],
            ),
          ),
          // Tombol Tutup Peta
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white30),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionPin(double w, double h, MissionModel m, int index) {
    final px = (m.mapPosition.dx / _worldW) * w;
    final py = (m.mapPosition.dy / _worldH) * h;
    final isDone = ProgressService.isMissionCompleted(m.id);

    return Positioned(
      left: px - 40,
      top: py - 46,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xF2081B30),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color:
                    isDone ? const Color(0xFF35D07F) : const Color(0xFFFFD54F),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDone ? Icons.check_circle_rounded : Icons.star_rounded,
                  color: isDone
                      ? const Color(0xFF35D07F)
                      : const Color(0xFFFFD54F),
                  size: 11,
                ),
                const SizedBox(width: 3),
                Text(
                  isDone ? 'SELESAI' : 'MISI ${index + 1}',
                  style: TextStyle(
                    color: isDone
                        ? const Color(0xFF35D07F)
                        : const Color(0xFFFFD54F),
                    fontWeight: FontWeight.bold,
                    fontSize: 8.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone
                  ? const Color(0xFF35D07F).withOpacity(0.2)
                  : const Color(0xFFFFD54F).withOpacity(0.2),
              border: Border.all(
                color:
                    isDone ? const Color(0xFF35D07F) : const Color(0xFFFFD54F),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.code_rounded,
              color: isDone ? const Color(0xFF35D07F) : const Color(0xFFFFD54F),
              size: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalPin(double w, double h) {
    final gx = (widget.goalPosition.dx / _worldW) * w;
    final gy = (widget.goalPosition.dy / _worldH) * h;

    return Positioned(
      left: gx - 30,
      top: gy - 44,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xF2081B30),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: const Color(0xFFFF4081),
                width: 1.0,
              ),
            ),
            child: const Text(
              'TUJUAN',
              style: TextStyle(
                color: Color(0xFFFF4081),
                fontWeight: FontWeight.w900,
                fontSize: 8.5,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFF4081).withOpacity(0.25),
              border: Border.all(
                color: const Color(0xFFFF4081),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.castle_rounded,
              color: Color(0xFFFF4081),
              size: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerPin(double w, double h) {
    final px = (widget.playerPosition.x / _worldW) * w;
    final py = (widget.playerPosition.y / _worldH) * h;

    return Positioned(
      left: px - 35,
      top: py - 46,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00E5FF), Color(0xFF0072FF)],
              ),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.4),
                  blurRadius: 6,
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_pin_circle, color: Colors.white, size: 10),
                SizedBox(width: 2),
                Text(
                  'KAMU',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 8.5,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00E5FF),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.8),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.navigation_rounded,
                color: Color(0xFF071426),
                size: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, bool isShort) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isShort ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1F38).withOpacity(0.95),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF00D9FF).withOpacity(0.25),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Legenda Peta
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _legendDot(const Color(0xFF00E5FF), 'Kamu'),
              const SizedBox(width: 10),
              _legendDot(const Color(0xFFFFD54F), 'Batu Misi'),
              const SizedBox(width: 10),
              _legendDot(const Color(0xFFFF4081), 'Kastil Tujuan'),
            ],
          ),

          // Tombol Kembali Ke Game
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.play_arrow_rounded, size: 16),
            label: const Text('KEMBALI KE GAME'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD54F),
              foregroundColor: const Color(0xFF071426),
              elevation: 2,
              padding: EdgeInsets.symmetric(
                horizontal: isShort ? 12 : 16,
                vertical: isShort ? 6 : 9,
              ),
              textStyle: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: isShort ? 10.5 : 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.6),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FullMapCanvasPainter extends CustomPainter {
  final Vector2Wrapper playerPos;
  final List<Offset> missions;
  final Offset goal;
  final double pulse;

  static const double worldW = 1280.0;
  static const double worldH = 720.0;

  _FullMapCanvasPainter({
    required this.playerPos,
    required this.missions,
    required this.goal,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / worldW;
    final scaleY = size.height / worldH;

    // 1. Gambar Jalur Petualangan Garis Putus-putus Bersinar
    final pathPoints = [
      Offset(180 * scaleX, 450 * scaleY), // Awal
      ...missions.map(
        (mission) => Offset(mission.dx * scaleX, mission.dy * scaleY),
      ),
      Offset(380 * scaleX, 510 * scaleY), // Masuk Jembatan
      Offset(760 * scaleX, 280 * scaleY), // Keluar Jembatan
      Offset(goal.dx * scaleX, goal.dy * scaleY), // Kastil
    ];

    final pathPaint = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final glowPathPaint = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
    for (int i = 1; i < pathPoints.length; i++) {
      path.lineTo(pathPoints[i].dx, pathPoints[i].dy);
    }

    canvas.drawPath(path, glowPathPaint);
    canvas.drawPath(path, pathPaint);

    // 2. Lingkaran Denyut Radar Pemain
    final px = playerPos.x * scaleX;
    final py = playerPos.y * scaleY;
    final auraRadius = 8.0 + (pulse * 12.0);
    final auraPaint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity((1.0 - pulse) * 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(Offset(px, py), auraRadius, auraPaint);
  }

  @override
  bool shouldRepaint(covariant _FullMapCanvasPainter oldDelegate) {
    return oldDelegate.playerPos != playerPos || oldDelegate.pulse != pulse;
  }
}
