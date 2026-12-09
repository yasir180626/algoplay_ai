import 'dart:math' as math;

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../models/mission_model.dart';
import '../widgets/mini_map_widget.dart';
import 'components/player_component.dart';
import 'components/emo_component.dart';
import 'components/mission_marker_component.dart';

class AlgoPlayIsometricGame extends FlameGame with HasCollisionDetection {
  late PlayerComponent player;
  late EmoComponent emo;
  late SpriteComponent backgroundMap;

  static const double mapWidth = 1280.0;
  static const double mapHeight = 720.0;

  @override
  bool get debugMode => false;

  final Function(MissionModel?)? onMissionProximityChanged;
  final VoidCallback? onPlayerFell;

  AlgoPlayIsometricGame({
    this.onMissionProximityChanged,
    this.onPlayerFell,
  });

  final List<MissionMarkerComponent> _markers = [];
  double joystickSensitivity = 1.0;

  // Kontrol Kamera & Zoom RPG
  bool followPlayer = true; // Default: true (Mode Kamera RPG Follow Karakter)
  double cameraZoom = 1.68; // Zoom RPG: Karakter tampil besar, fokus & imersif

  // Notifier untuk Mini Map & Full Map secara Real-Time
  final ValueNotifier<Vector2Wrapper> playerPositionNotifier =
      ValueNotifier<Vector2Wrapper>(const Vector2Wrapper(180, 450));
  final ValueNotifier<Rect> cameraRectNotifier =
      ValueNotifier<Rect>(const Rect.fromLTWH(0, 0, 1280, 720));
  Rect? _lastPublishedCameraRect;

  final List<MissionModel> worldMissions = [
    const MissionModel(
      id: 'w1_m1',
      title: 'Level 1: Menyusun Perintah Pertama',
      description: 'Susun potongan blok kode agar EMO dapat menampilkan sapaan "Halo Dunia!".',
      learningSummary: 'Fungsi print() digunakan untuk menampilkan baris teks ke layar output.',
      type: ChallengeType.codePuzzle,
      xpReward: 50,
      mapPosition: Offset(310, 450),
    ),
  ];

  MissionModel? nearMission;

  @override
  Color backgroundColor() => const Color(0xFF071426);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // 💡 1. KUNCI VIEWPORT KE 1280x720 (Otomatis menyesuaikan skala di semua ukuran layar HP)
    camera.viewport = FixedResolutionViewport(resolution: Vector2(1280, 720));

    try {
      images.prefix = 'assets/';
      final mapSprite = await loadSprite('backgrounds/map_back.png');
      backgroundMap = SpriteComponent(
        sprite: mapSprite,
        size: Vector2(1280, 720),
        position: Vector2.zero(),
      );
      add(backgroundMap);
    } catch (_) {}

    for (final mission in worldMissions) {
      final marker = MissionMarkerComponent(mission: mission);
      marker.debugMode = false;
      _markers.add(marker);
      add(marker);
    }

    player = PlayerComponent(position: Vector2(180, 450));
    player.debugMode = false;

    emo = EmoComponent(targetPlayer: player, position: Vector2(140, 410));
    emo.debugMode = false;

    add(player);
    add(emo);

    // 2. Setting Kamera RPG Focus: Karakter sedikit di bawah tengah (0.5, 0.58)
    // agar area depan/atas jalan isometrik terlihat luas
    camera.viewfinder.anchor = const Anchor(0.5, 0.58);
    camera.viewfinder.zoom = cameraZoom;
    _updateCamera(0.016, instant: true);
  }

  /// Memperbarui posisi kamera dengan interpolasi halus (smooth damping)
  /// dan penguncian batas peta (clamping), agar tidak pernah menampilkan area kosong di luar map.
  void _updateCamera(double dt, {bool instant = false}) {
    if (!followPlayer) {
      camera.viewfinder.anchor = Anchor.center;
      camera.viewfinder.position = Vector2(mapWidth / 2, mapHeight / 2);
      _updateCameraNotifier();
      return;
    }

    camera.viewfinder.anchor = const Anchor(0.5, 0.58);
    final ax = camera.viewfinder.anchor.x;
    final ay = camera.viewfinder.anchor.y;
    final visibleW = mapWidth / cameraZoom;
    final visibleH = mapHeight / cameraZoom;

    // Batas pergerakan kamera di dalam dunia (0..mapWidth, 0..mapHeight)
    final minCamX = ax * visibleW;
    final maxCamX = mapWidth - (1.0 - ax) * visibleW;
    final minCamY = ay * visibleH;
    final maxCamY = mapHeight - (1.0 - ay) * visibleH;

    double targetX = player.position.x;
    double targetY = player.position.y;

    if (minCamX <= maxCamX) {
      targetX = targetX.clamp(minCamX, maxCamX);
    } else {
      targetX = mapWidth / 2;
    }

    if (minCamY <= maxCamY) {
      targetY = targetY.clamp(minCamY, maxCamY);
    } else {
      targetY = mapHeight / 2;
    }

    if (instant) {
      camera.viewfinder.position = Vector2(targetX, targetY);
    } else {
      final factor = 1 - math.exp(-7.5 * dt);
      camera.viewfinder.position.x +=
          (targetX - camera.viewfinder.position.x) * factor;
      camera.viewfinder.position.y +=
          (targetY - camera.viewfinder.position.y) * factor;
    }

    _updateCameraNotifier();
  }

  void _updateCameraNotifier() {
    final ax = camera.viewfinder.anchor.x;
    final ay = camera.viewfinder.anchor.y;
    final visibleW = mapWidth / camera.viewfinder.zoom;
    final visibleH = mapHeight / camera.viewfinder.zoom;
    final left = camera.viewfinder.position.x - ax * visibleW;
    final top = camera.viewfinder.position.y - ay * visibleH;

    final cameraRect = Rect.fromLTWH(left, top, visibleW, visibleH);
    final lastRect = _lastPublishedCameraRect;
    if (lastRect == null ||
        (cameraRect.left - lastRect.left).abs() >= 1 ||
        (cameraRect.top - lastRect.top).abs() >= 1 ||
        (cameraRect.width - lastRect.width).abs() >= 1 ||
        (cameraRect.height - lastRect.height).abs() >= 1) {
      _lastPublishedCameraRect = cameraRect;
      cameraRectNotifier.value = cameraRect;
    }
    playerPositionNotifier.value =
        Vector2Wrapper(player.position.x, player.position.y);
  }

  /// Mengubah mode kamera dan level zoom secara dinamis
  void setCameraMode({bool? follow, double? zoom}) {
    if (follow != null) {
      followPlayer = follow;
    }
    if (zoom != null) {
      cameraZoom = zoom;
      camera.viewfinder.zoom = cameraZoom;
    }
    _updateCamera(0.016, instant: true);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (player.isDead) return;

    _updateCamera(dt);
    _checkMissionProximity();
    _checkSafePath();
  }

  void _checkSafePath() {
    final pos = player.position;
    bool isOnSafeZone = false;

    if (pos.x >= 40 && pos.x <= 380 && pos.y >= 300 && pos.y <= 620) {
      isOnSafeZone = true;
    } else if (pos.x > 380 && pos.x < 760) {
      double startX = 380;
      double startY = 510;
      double endX = 760;
      double endY = 280;

      double progress = (pos.x - startX) / (endX - startX);
      double expectedY = startY + progress * (endY - startY);
      double ropeBoundary = 40.0; 

      player.position.y = pos.y.clamp(expectedY - ropeBoundary, expectedY + ropeBoundary);
      isOnSafeZone = true;
    } else if (pos.x >= 760 && pos.x <= 1240 && pos.y >= 80 && pos.y <= 420) {
      isOnSafeZone = true;
    }

    if (!isOnSafeZone) {
      player.isDead = true;
      if (onPlayerFell != null) {
        onPlayerFell!();
      }
    }
  }

  void _checkMissionProximity() {
    MissionModel? detected;

    for (int i = 0; i < worldMissions.length; i++) {
      final mission = worldMissions[i];
      final marker = _markers[i];

      final missionPos = Vector2(mission.mapPosition.dx, mission.mapPosition.dy);
      final distance = (player.position - missionPos).length;

      final isNear = distance < 65.0;
      marker.isHighlighted = isNear;

      if (isNear) {
        detected = mission;
      }
    }

    if (detected != nearMission) {
      nearMission = detected;
      if (onMissionProximityChanged != null) {
        onMissionProximityChanged!(nearMission);
      }
    }
  }

  void onJoystickMove(Offset direction) {
    player.updateJoystickInput(direction, sensitivity: joystickSensitivity);
  }

  void respawnPlayer() {
    player.isDead = false;
    player.position = Vector2(180, 450);
    _updateCamera(0.016, instant: true);
  }
}