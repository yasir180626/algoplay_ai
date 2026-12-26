import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VirtualJoystick extends StatefulWidget {
  final ValueChanged<Offset> onDirectionChanged;

  const VirtualJoystick({super.key, required this.onDirectionChanged});

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  Offset _dragPosition = Offset.zero;
  final double _radius = 45.0;
  double _scale = 1.0;
  double _opacity = 0.85;

  @override
  void initState() {
    super.initState();
    _loadControlPreferences();
  }

  Future<void> _loadControlPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _scale = (prefs.getDouble('joystick_scale') ?? 1.0).clamp(0.7, 1.4);
        _opacity = (prefs.getDouble('control_opacity') ?? 0.85).clamp(0.3, 1.0);
      });
    } catch (_) {}
  }

  void _updatePosition(Offset localPosition) {
    final center = Offset(_radius, _radius);
    final delta = localPosition - center;
    final distance = delta.distance;

    if (distance <= _radius) {
      _dragPosition = delta;
    } else {
      final angle = atan2(delta.dy, delta.dx);
      _dragPosition = Offset(cos(angle) * _radius, sin(angle) * _radius);
    }

    // Normalisasi vektor ke rentang (-1.0 s/d 1.0)
    final normalized = Offset(
      _dragPosition.dx / _radius,
      _dragPosition.dy / _radius,
    );

    widget.onDirectionChanged(normalized);
    setState(() {});
  }

  void _resetPosition() {
    setState(() {
      _dragPosition = Offset.zero;
    });
    widget.onDirectionChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _opacity,
      child: Transform.scale(
        scale: _scale,
        child: GestureDetector(
          onPanStart: (details) => _updatePosition(details.localPosition),
          onPanUpdate: (details) => _updatePosition(details.localPosition),
          onPanEnd: (_) => _resetPosition(),
          child: Container(
            width: _radius * 2,
            height: _radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withOpacity(0.35),
              border: Border.all(
                  color: const Color(0xFF00D9FF).withOpacity(0.5), width: 2),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: _dragPosition,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF00D9FF),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFF00D9FF),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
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