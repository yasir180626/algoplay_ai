
import 'package:flutter/material.dart';

class AnimatedEmoCharacter extends StatefulWidget {
  const AnimatedEmoCharacter({
    super.key,
    required this.imageAsset,
    required this.color,
    required this.fallbackIcon,
    this.size = 160,
  });

  final String imageAsset;
  final Color color;
  final IconData fallbackIcon;
  final double size;

  @override
  State<AnimatedEmoCharacter> createState() =>
      _AnimatedEmoCharacterState();
}

class _AnimatedEmoCharacterState extends State<AnimatedEmoCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _floatAnimation;
  late final Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _floatAnimation = Tween<double>(
      begin: -15,
      end: 15,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _rotateAnimation = Tween<double>(
      begin: -0.06,
      end: 0.06,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size + 30,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final glow = 12 + (_controller.value * 18);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(0, _floatAnimation.value),
                child: Transform.rotate(
                  angle: _rotateAnimation.value,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withOpacity(0.5),
                          blurRadius: glow,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      widget.imageAsset,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          widget.fallbackIcon,
                          size: widget.size * 0.7,
                          color: widget.color,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}