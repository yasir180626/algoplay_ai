import 'dart:math';
import 'package:flame/components.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'player_component.dart';

class EmoComponent extends SpriteComponent with HasGameRef {
  final PlayerComponent targetPlayer;
  double _timeAcc = 0;

  EmoComponent({required this.targetPlayer, required Vector2 position})
      : super(
          position: position,
          size: Vector2(36, 36),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    gameRef.images.prefix = 'assets/';

    // Load EMO Skin sesuai pilihan di Lobby
    final prefs = await SharedPreferences.getInstance();
    final selectedEmo = prefs.getString('selected_emo') ?? 'characters/emo_robot.png';

    try {
      sprite = await gameRef.loadSprite(selectedEmo);
    } catch (_) {
      sprite = await gameRef.loadSprite('characters/emo_robot.png');
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _timeAcc += dt;

    if (targetPlayer.isDead) return;

    final targetPos = targetPlayer.position + Vector2(-35, -45);
    position.setFrom(Vector2(
      position.x + (targetPos.x - position.x) * 0.1,
      position.y + (targetPos.y - position.y) * 0.1,
    ));

    position.y += sin(_timeAcc * 5) * 0.35;
  }
}