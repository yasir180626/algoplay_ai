import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlayerComponent extends SpriteComponent with HasGameRef {
  Vector2 velocity = Vector2.zero();
  double moveSpeed = 180.0;
  bool isDead = false;

  PlayerComponent({required Vector2 position})
      : super(
          position: position,
          size: Vector2(54, 72),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    gameRef.images.prefix = 'assets/';

    // Load Karakter sesuai pilihan di Lobby / Settings
    final prefs = await SharedPreferences.getInstance();
    final selectedCharacter = prefs.getString('selected_character') ?? 'characters/player_front.png';

    try {
      sprite = await gameRef.loadSprite(selectedCharacter);
    } catch (_) {
      sprite = await gameRef.loadSprite('characters/player_front.png');
    }
  }

  void updateJoystickInput(Offset direction, {double sensitivity = 1.0}) {
    if (isDead || direction == Offset.zero) {
      velocity = Vector2.zero();
      return;
    }

    final isoX = direction.dx - direction.dy;
    final isoY = (direction.dx + direction.dy) * 0.5;

    velocity = Vector2(isoX, isoY).normalized() * (moveSpeed * sensitivity);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isDead) {
      position += velocity * dt;
    }
  }
}