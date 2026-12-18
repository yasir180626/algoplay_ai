import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_unity_widget_2/flutter_unity_widget_2.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/adventure_progress_service.dart';

class UnityGameScreen extends StatefulWidget {
  final String selectedCharacter;
  final int level;

  const UnityGameScreen({
    super.key,
    required this.selectedCharacter,
    this.level = 1,
  });

  @override
  State<UnityGameScreen> createState() => _UnityGameScreenState();
}

class _UnityGameScreenState extends State<UnityGameScreen> {
  UnityWidgetController? _controller;
  late final Future<void> _settingsFuture;
  late final Future<void> _orientationFuture;

  String _graphics = 'Tinggi';
  int _fps = 60;
  bool _loading = true;
  bool _isExiting = false;
  bool _unityUnloaded = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _orientationFuture = _setLandscapeOrientation();
    _settingsFuture = _loadSettings();
  }

  Future<void> _setLandscapeOrientation() async {
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } catch (error, stackTrace) {
      debugPrint('Gagal mengatur orientasi landscape: $error\n$stackTrace');
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _graphics = prefs.getString('game_settings_graphics') ?? 'Tinggi';
    _fps = prefs.getInt('set_fps') == 30 ? 30 : 60;
  }

  void _onUnityCreated(UnityWidgetController controller) {
    _controller = controller;
    unawaited(_initializeUnity(controller));
  }

  Future<void> _initializeUnity(UnityWidgetController controller) async {
    try {
      await Future.wait([_settingsFuture, _orientationFuture]);
      if (!mounted || _isExiting) return;

      await controller.postMessage(
        'GameManager',
        'SetPlayerCharacter',
        widget.selectedCharacter,
      );
      await controller.postMessage(
        'GameManager',
        'LoadLevel',
        widget.level.toString(),
      );
      await controller.postMessage(
        'GameManager',
        'SetGraphics',
        _graphics,
      );
      await controller.postMessage(
        'GameManager',
        'SetFPS',
        _fps.toString(),
      );

      if (mounted) setState(() => _loading = false);
    } catch (error, stackTrace) {
      debugPrint('Gagal menyiapkan Unity: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Unity gagal disiapkan. Periksa konfigurasi permainan.';
      });
    }
  }

  Future<void> _onUnityMessage(dynamic message) async {
    final data = message.toString();
    if (data == 'EXIT_TO_MENU') {
      await _exitToMap();
      return;
    }

    final parts = data.split(':');
    if (parts.length != 3 || parts[0] != 'LEVEL_COMPLETE') return;

    final completedLevel = int.tryParse(parts[1]);
    final stars = int.tryParse(parts[2]);
    if (completedLevel == null ||
        completedLevel != widget.level ||
        stars == null) {
      return;
    }

    try {
      await AdventureProgressService.completeLevel(completedLevel, stars);
    } catch (error, stackTrace) {
      debugPrint('Gagal menyimpan progres level: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres level gagal disimpan.')),
      );
    }
  }

  Future<void> _exitToMap() async {
    if (_isExiting) return;
    _isExiting = true;

    try {
      await _controller?.pause();
    } catch (error, stackTrace) {
      debugPrint('Gagal menjeda Unity saat keluar: $error\n$stackTrace');
    }
    await _unloadUnity();

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _unloadUnity() async {
    final controller = _controller;
    if (controller == null || _unityUnloaded) return;
    _unityUnloaded = true;

    try {
      await controller.unload();
    } catch (error, stackTrace) {
      debugPrint('Gagal melepas resource Unity: $error\n$stackTrace');
    }
  }

  @override
  void dispose() {
    unawaited(_unloadUnity());
    unawaited(_setLandscapeOrientation());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_exitToMap());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            UnityWidget(
              fullscreen: true,
              onUnityCreated: _onUnityCreated,
              onUnityMessage: _onUnityMessage,
            ),
            if (_loading || _errorMessage != null)
              ColoredBox(
                color: const Color(0xFF071426),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loading)
                        const CircularProgressIndicator(
                          color: Color(0xFFFFD54F),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        _errorMessage ?? 'Memuat Map Petualangan...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              child: SafeArea(
                child: IconButton(
                  onPressed: _exitToMap,
                  tooltip: 'Kembali ke World Map',
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: Colors.white,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
