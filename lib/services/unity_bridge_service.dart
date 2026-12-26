import 'dart:async';
import 'package:flutter/services.dart';

class UnityBridgeService {
  UnityBridgeService._();
  static final UnityBridgeService instance = UnityBridgeService._();

  static const MethodChannel _channel = MethodChannel('algoplay/unity_bridge');

  final StreamController<String> _messagesController =
      StreamController<String>.broadcast();

  bool _initialized = false;

  Stream<String> get messages => _messagesController.stream;

  void init() {
    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onUnityMessage') {
        final payload = call.arguments?.toString() ?? '';
        if (payload.isNotEmpty) {
          _messagesController.add(payload);
        }
      }
    });
  }

  Future<void> openUnity({
    String? character,
    int? level,
    String? graphics,
    int? fps,
  }) async {
    init();
    await _channel.invokeMethod<bool>('openUnity', {
      if (character != null) 'character': character,
      if (level != null) 'level': level,
      if (graphics != null) 'graphics': graphics,
      if (fps != null) 'fps': fps,
    });
  }

  Future<void> sendToUnity(String method, String param) async {
    init();
    await _channel.invokeMethod<bool>('sendToUnity', {
      'method': method,
      'param': param,
    });
  }

  Future<void> setPlayerCharacter(String character) =>
      sendToUnity('SetPlayerCharacter', character);

  Future<void> loadLevel(int level) =>
      sendToUnity('LoadLevel', level.toString());

  Future<void> setGraphics(String graphics) =>
      sendToUnity('SetGraphics', graphics);

  Future<void> setFps(int fps) =>
      sendToUnity('SetFPS', fps.toString());

  Future<void> backToFlutter() =>
      sendToUnity('BackToFlutter', '');

  Future<void> bringFlutterToFront() async {
    init();
    await _channel.invokeMethod<bool>('bringFlutterToFront');
  }
}
