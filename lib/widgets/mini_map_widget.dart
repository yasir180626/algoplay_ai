import 'package:flutter/material.dart';

/// Widget Mini Map RPG untuk menampilkan peta kecil interaktif di pojok kanan atas gameplay.
class MiniMapWidget extends StatefulWidget {
  final ValueNotifier<Vector2Wrapper> playerPositionNotifier;
  final ValueNotifier<Rect> cameraRectNotifier;
  final List<Offset> missionPositions;
  final Offset goalPosition;
  final VoidCallback onTap;
  final double width;
  final double height;

  const MiniMapWidget({
    super.key,
    required this.playerPositionNotifier,
    required this.cameraRectNotifier,
    required this.onTap,
    this.missionPositions = const [Offset(310, 450)],
    this.goalPosition = const Offset(1050, 200),
    this.width = 152.0,
    this.height = 85.5, // 16:9 aspect ratio (152 / 1.777)
  });

  @override
  State<MiniMapWidget> createState() => _MiniMapWidgetState();
}

/// Wrapper sederhana untuk koordinat Vector2 agar tidak bentrok impor Vector2 Flame
class Vector2Wrapper {
  final double x;
  final double y;

  const Vector2Wrapper(this.x, this.y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Vector2Wrapper &&
          runtimeType == other.runtimeType &&
          (x - other.x).abs() < 0.5 &&
          (y - other.y).abs() < 0.5;

  @override
  int get hashCode => Object.hash((x / 2).round(), (y / 2).round());
}

class _MiniMapWidgetState extends State<MiniMapWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: const Color(0xFF00D9FF).withOpacity(0.3),
        highlightColor: const Color(0xFFFFD54F).withOpacity(0.2),
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF00D9FF).withOpacity(0.85),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00D9FF).withOpacity(0.35),
                blurRadius: 10,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Gambar latar peta berukuran kecil
                Image.asset(
                  'assets/backgrounds/map_back.png',
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF0B1B2F),
                  ),
                ),

                // 2. Overlay gradient gelap tipis agar visual marker lebih kontras
                Container(
                  color: Colors.black.withOpacity(0.22),
                ),

                // 3. Custom Painter untuk viewport kamera, misi, tujuan, dan pemain
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return ValueListenableBuilder<Vector2Wrapper>(
                      valueListenable: widget.playerPositionNotifier,
                      builder: (context, playerPos, _) {
                        return ValueListenableBuilder<Rect>(
                          valueListenable: widget.cameraRectNotifier,
                          builder: (context, cameraRect, _) {
                            return CustomPaint(
                              painter: _MiniMapPainter(
                                playerPos: playerPos,
                                cameraRect: cameraRect,
                                missions: widget.missionPositions,
                                goal: widget.goalPosition,
                                pulseProgress: _pulseController.value,
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),

                // 4. Header label Mini Map & Ikon Expand
                Positioned(
                  top: 3,
                  left: 6,
                  right: 4,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xE6081B30),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFFFFD54F).withOpacity(0.7),
                            width: 0.8,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.explore_rounded,
                              color: Color(0xFFFFD54F),
                              size: 10,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'PETA',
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
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ],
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

class _MiniMapPainter extends CustomPainter {
  final Vector2Wrapper playerPos;
  final Rect cameraRect;
  final List<Offset> missions;
  final Offset goal;
  final double pulseProgress;

  // Ukuran dunia game AlgoPlay
  static const double worldW = 1280.0;
  static const double worldH = 720.0;

  _MiniMapPainter({
    required this.playerPos,
    required this.cameraRect,
    required this.missions,
    required this.goal,
    required this.pulseProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / worldW;
    final scaleY = size.height / worldH;

    // 1. Gambar Area Kotak Kamera (Camera Viewport Frame)
    if (cameraRect.width > 0 && cameraRect.height > 0) {
      final camRectScaled = Rect.fromLTWH(
        cameraRect.left * scaleX,
        cameraRect.top * scaleY,
        cameraRect.width * scaleX,
        cameraRect.height * scaleY,
      );

      final camFillPaint = Paint()
        ..color = const Color(0xFF00D9FF).withOpacity(0.12)
        ..style = PaintingStyle.fill;
      canvas.drawRect(camRectScaled, camFillPaint);

      final camBorderPaint = Paint()
        ..color = const Color(0xFF00D9FF).withOpacity(0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRect(camRectScaled, camBorderPaint);
    }

    // 2. Gambar Titik Misi (Batu Kode)
    for (final mission in missions) {
      final mx = mission.dx * scaleX;
      final my = mission.dy * scaleY;

      // Glow Misi
      final missionGlow = Paint()
        ..color = const Color(0xFFFFD54F).withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(mx, my), 4.5, missionGlow);

      // Titik Misi Emas
      final missionDot = Paint()
        ..color = const Color(0xFFFFD54F)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(mx, my), 2.5, missionDot);
    }

    // 3. Gambar Titik Kastil Tujuan (Goal)
    final gx = goal.dx * scaleX;
    final gy = goal.dy * scaleY;
    final goalGlow = Paint()
      ..color = const Color(0xFFFF4081).withOpacity(0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(gx, gy), 5.0, goalGlow);

    final goalDot = Paint()
      ..color = const Color(0xFFFF4081)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(gx, gy), 3.0, goalDot);

    // 4. Gambar Posisi Karakter Utama (Player Beacon with Pulse)
    final px = playerPos.x * scaleX;
    final py = playerPos.y * scaleY;

    // Gelombang radar berdenyut di sekitar karakter
    final radarRadius = 3.5 + (pulseProgress * 5.0);
    final radarPaint = Paint()
      ..color =
          const Color(0xFF00E5FF).withOpacity((1.0 - pulseProgress) * 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(Offset(px, py), radarRadius, radarPaint);

    // Glow inti karakter
    final playerGlow = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.7)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(Offset(px, py), 4.0, playerGlow);

    // Titik pusat karakter (Warna Putih - Cyan Terang)
    final playerCore = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(px, py), 2.4, playerCore);
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) {
    return oldDelegate.playerPos != playerPos ||
        oldDelegate.cameraRect != cameraRect ||
        oldDelegate.pulseProgress != pulseProgress;
  }
}
