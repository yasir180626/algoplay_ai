import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/mission_model.dart';

class MissionMarkerComponent extends PositionComponent {
  final MissionModel mission;
  bool isHighlighted = false;
  double _animationTimer = 0;

  MissionMarkerComponent({required this.mission})
      : super(
          position: Vector2(mission.mapPosition.dx, mission.mapPosition.dy),
          size: Vector2(60, 60),
          anchor: Anchor.center,
        );

  @override
  void update(double dt) {
    super.update(dt);
    _animationTimer += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Efek cahaya dan tanda masuk hanya muncul saat karakter mendekati batu
    if (isHighlighted) {
      final center = Offset(size.x / 2, size.y / 2);

      // 1. EFEK CAHAYA BERSINAR DI ATAS BATU (GLOWING AURA)
      final glowRadius = 32.0 + sin(_animationTimer * 6) * 6; // Animasi denyut cahaya
      final glowPaint = Paint()
        ..color = const Color(0xFF00E5FF).withOpacity(0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

      canvas.drawCircle(center, glowRadius, glowPaint);

      // Cincin Neon Emas Interaktif
      final ringPaint = Paint()
        ..color = const Color(0xFFFFD54F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, glowRadius * 0.75, ringPaint);

      // 2. TANDA MASUK MELAYANG (FLOATING ENTER MARK)
      final floatY = -30.0 + sin(_animationTimer * 4) * 5; // Animasi mengapung naik-turun

      // Background Pin Emas
      final pinPaint = Paint()..color = const Color(0xFFFFD54F);
      final pinRRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, floatY),
          width: 60,
          height: 24,
        ),
        const Radius.circular(12),
      );
      canvas.drawRRect(pinRRect, pinPaint);

      // Teks "MASUK"
      final textPainter = TextPainter(
        text: const TextSpan(
          text: '▼ MASUK',
          style: TextStyle(
            color: Color(0xFF08111F),
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(center.dx - textPainter.width / 2, floatY - textPainter.height / 2),
      );
    }
  }
}