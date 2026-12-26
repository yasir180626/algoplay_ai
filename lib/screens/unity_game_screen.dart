import 'dart:async';
import 'package:flutter/material.dart';
import '../services/lobby_bgm_service.dart';
import '../services/unity_bridge_service.dart';

class UnityGameScreen extends StatefulWidget {
  final String? _selectedCharacterOverride;
  final int? _levelOverride;
  final String character;
  final int initialLevel;
  final String graphics;
  final int fps;
  final void Function(int level, int stars)? onLevelComplete;

  const UnityGameScreen({
    super.key,
    this.character = 'Timo',
    String? selectedCharacter,
    this.initialLevel = 1,
    int? level,
    this.graphics = 'medium',
    this.fps = 60,
    this.onLevelComplete,
  })  : _selectedCharacterOverride = selectedCharacter,
        _levelOverride = level;

  @override
  State<UnityGameScreen> createState() => _UnityGameScreenState();
}

class _UnityGameScreenState extends State<UnityGameScreen> {
  final UnityBridgeService _bridge = UnityBridgeService.instance;
  StreamSubscription<String>? _sub;

  bool _isLaunching = false;
  bool _unityReady = false;
  String _lastStatus = 'Siap membuka Unity';
  late String _selectedCharacter;
  late int _activeLevel;

  @override
  void initState() {
    super.initState();
    _selectedCharacter = widget._selectedCharacterOverride ?? widget.character;
    _activeLevel = widget._levelOverride ?? widget.initialLevel;
    unawaited(LobbyBgmService.instance.pauseForGame());
    _bridge.init();

    _sub = _bridge.messages.listen(_handleUnityMessage);
    WidgetsBinding.instance.addPostFrameCallback((_) => _launchUnity());
  }

  void _handleUnityMessage(String message) {
    if (!mounted) return;

    setState(() => _lastStatus = message);

    if (message.startsWith('UNITY_READY')) {
      setState(() {
        _unityReady = true;
        _isLaunching = false;
      });
    } else if (message.startsWith('CHARACTER_SET:')) {
      setState(() {
        _selectedCharacter = message.split(':').last.trim();
      });
    } else if (message.startsWith('LEVEL_LOADED:')) {
      final parts = message.split(':');
      if (parts.length >= 2) {
        final lvl = int.tryParse(parts[1]);
        if (lvl != null) setState(() => _activeLevel = lvl);
      }
    } else if (message.startsWith('LEVEL_COMPLETE:')) {
      final parts = message.split(':');
      if (parts.length >= 3) {
        final lvl = int.tryParse(parts[1]) ?? _activeLevel;
        final stars = int.tryParse(parts[2]) ?? 0;
        widget.onLevelComplete?.call(lvl, stars);
      }
    } else if (message == 'EXIT_TO_MENU') {
      _bridge.bringFlutterToFront();
    }
  }

  Future<void> _launchUnity() async {
    if (_isLaunching) return;
    setState(() {
      _isLaunching = true;
      _lastStatus = 'Membuka UnityPlayerActivity...';
    });

    try {
      await _bridge.openUnity(
        character: _selectedCharacter,
        level: _activeLevel,
        graphics: widget.graphics,
        fps: widget.fps,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLaunching = false;
        _lastStatus = 'Gagal membuka Unity: $e';
      });
    }
  }

  Future<void> _switchCharacter(String character) async {
    setState(() => _selectedCharacter = character);
    await _bridge.setPlayerCharacter(character);
    await _launchUnity();
  }

  Future<void> _loadLevel(int level) async {
    setState(() => _activeLevel = level);
    await _bridge.loadLevel(level);
    await _launchUnity();
  }

  @override
  void dispose() {
    _sub?.cancel();
    unawaited(LobbyBgmService.instance.resumeFromGame());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AlgoPlay AI — Unity Bridge'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status: $_lastStatus'),
                    const SizedBox(height: 6),
                    Text('Karakter: $_selectedCharacter  |  Level: $_activeLevel'),
                    Text('Unity Ready: ${_unityReady ? "Ya" : "Menunggu"}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _launchUnity,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Masuk / Kembali ke Game Unity'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _switchCharacter('Timo'),
                    child: const Text('Set Timo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _switchCharacter('Milo'),
                    child: const Text('Set Milo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [1, 2, 3, 4, 5].map((lvl) {
                return ChoiceChip(
                  label: Text('Level $lvl'),
                  selected: _activeLevel == lvl,
                  onSelected: (_) => _loadLevel(lvl),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}



