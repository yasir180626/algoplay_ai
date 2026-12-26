import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../services/ai/ai_provider_manager.dart';
import '../../services/gemini_chat_service.dart';
import '../../utils/fullscreen_helper.dart';
import 'emo_state.dart';

class EmoAiScreen extends StatefulWidget {
  const EmoAiScreen({super.key});

  @override
  State<EmoAiScreen> createState() => _EmoAiScreenState();
}

class _EmoAiScreenState extends State<EmoAiScreen>
    with TickerProviderStateMixin {
  static const Color _navy = Color(0xFF041226);
  static const Color _panel = Color(0xFF0B1E36);
  static const Color _cyan = Color(0xFF00E5FF);

  final TextEditingController _controller = TextEditingController();
  final ScrollController _dialogueScrollController = ScrollController();
  final AIProviderManager _aiManager = AIProviderManager();
  final GeminiChatService _chatService = GeminiChatService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  final SpeechToText _speechToText = SpeechToText();

  late final AnimationController _hoverController;
  late final AnimationController _waveController;
  late final StreamSubscription<void> _audioCompleteSub;

  final List<_ChatMessage> _chatHistory = [
    const _ChatMessage(
      text: 'Halo Coder! Tanya apa saja soal algoritma atau koding, ya!',
      isEmo: true,
    ),
  ];

  String _fullEmoResponse =
      'Halo Coder! Tanya apa saja soal algoritma atau koding, ya!';
  String _visibleEmoResponse =
      'Halo Coder! Tanya apa saja soal algoritma atau koding, ya!';
  String _emoStatus = 'SIAP MEMBANTU';

  bool _isSpeaking = false;
  bool _isMuted = false;
  bool _isListening = false;
  bool _speechAvailable = false;
  bool _isSending = false;

  Timer? _typewriterTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    FullscreenHelper.enableFullscreen();
    loadSelectedEmo();
    _audioCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });

    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _initVoiceEngines();
  }

  Future<void> _initVoiceEngines() async {
    await _flutterTts.setLanguage('id-ID');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setPitch(1.06);

    _flutterTts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _flutterTts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _flutterTts.setErrorHandler((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });

    try {
      _speechAvailable = await _speechToText.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );
    } catch (_) {
      _speechAvailable = false;
    }
  }

  @override
  void dispose() {
    _typewriterTimer?.cancel();
    _hoverController.dispose();
    _waveController.dispose();
    _controller.dispose();
    _dialogueScrollController.dispose();
    unawaited(_audioCompleteSub.cancel());
    _chatService.close();
    unawaited(_flutterTts.stop());
    unawaited(_speechToText.stop());
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  void _startTypewriterOnly(String text, {int stepMs = 48}) {
    _typewriterTimer?.cancel();
    setState(() {
      _fullEmoResponse = text;
      _visibleEmoResponse = '';
    });

    int index = 0;
    _typewriterTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (index >= text.length) {
        setState(() => _visibleEmoResponse = text);
        timer.cancel();
        return;
      }
      index = math.min(index + 1, text.length);
      setState(() {
        _visibleEmoResponse = text.substring(0, index);
      });
      if (_dialogueScrollController.hasClients) {
        _dialogueScrollController.jumpTo(
          _dialogueScrollController.position.maxScrollExtent,
        );
      }
    });
  }

  String _cleanTextForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'```[\s\S]*?```'), ' Berikut contoh kodenya. ')
        .replaceAll(RegExp(r'[*_`#>]'), '')
        .replaceAll(':', ',')
        .replaceAll('/', ' atau ')
        .replaceAll('\n', '. ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _voiceForEmo(String emoId) {
    switch (emoId) {
      case 'emo_wizard':
        return 'Puck';
      case 'emo_cyber':
        return 'Fenrir';
      default:
        return 'Aoede';
    }
  }

  Future<void> _speakAndAnimateText(
    String text, {
    bool autoSpeak = true,
  }) async {
    _typewriterTimer?.cancel();
    _fullEmoResponse = text;

    if (!autoSpeak || _isMuted) {
      setState(() => _emoStatus = 'SIAP MEMBANTU');
      _startTypewriterOnly(text, stepMs: 28);
      return;
    }

    final cleaned = _cleanTextForSpeech(text);
    if (cleaned.isEmpty) {
      _startTypewriterOnly(text, stepMs: 28);
      return;
    }

    await _audioPlayer.stop();
    await _flutterTts.stop();

    if (mounted) {
      setState(() {
        _emoStatus = 'MENYIAPKAN SUARA...';
        _visibleEmoResponse = 'Menyiapkan suara...';
      });
    }

    try {
      final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
      final audioBytes = await _chatService.synthesizeSpeech(
        text: cleaned,
        personality: emo['personality'] as String,
        voice: _voiceForEmo(emo['id'] as String),
      );
      if (!mounted || _isMuted) return;

      final pcmBytes = math.max(0, audioBytes.length - 44);
      final durationMs = (pcmBytes / 48.0).round();
      final msPerChar = text.isNotEmpty
          ? (durationMs / text.length).clamp(32, 75).round()
          : 48;

      setState(() {
        _isSpeaking = true;
        _emoStatus = 'BERBICARA';
      });

      await _audioPlayer.play(
        BytesSource(audioBytes, mimeType: 'audio/wav'),
      );
      _startTypewriterOnly(text, stepMs: msPerChar);
    } catch (e) {
      debugPrint('Suara neural fallback ke TTS lokal: $e');
      if (!mounted || _isMuted) return;
      setState(() {
        _isSpeaking = true;
        _emoStatus = 'BERBICARA';
      });
      unawaited(_flutterTts.speak(cleaned));
      _startTypewriterOnly(text, stepMs: 52);
    }
  }

  Future<void> _toggleMute() async {
    final nextMuted = !_isMuted;
    setState(() => _isMuted = nextMuted);
    if (nextMuted) {
      await _audioPlayer.stop();
      await _flutterTts.stop();
      if (mounted) setState(() => _isSpeaking = false);
    } else {
      await _speakAndAnimateText(_fullEmoResponse);
    }
  }

  Future<void> _sendMessage([String? customText]) async {
    final question = (customText ?? _controller.text).trim();
    if (question.isEmpty || _isSending) return;

    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
    }
    await _audioPlayer.stop();
    await _flutterTts.stop();
    _typewriterTimer?.cancel();

    final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
    final characterName = emo['name'] as String;
    final personality = emo['personality'] as String;

    final history = _chatHistory
        .where((m) => !m.isError)
        .skip(1)
        .map((m) => {
              'role': m.isEmo ? 'assistant' : 'user',
              'content': m.text,
            })
        .toList()
        .reversed
        .take(10)
        .toList()
        .reversed
        .toList();

    final fullPrompt =
        'Kamu adalah $characterName, tutor AI robot di aplikasi AlgoPlay. '
        'Kepribadianmu $personality. Jawab dalam bahasa Indonesia dengan gaya percakapan '
        'yang ramah, ringkas (maksimal 3-4 kalimat singkat agar nyaman dibaca dan didengar), '
        'jelas, dan menyemangati belajar algoritma serta pemrograman. '
        'Pertanyaan pengguna: $question';

    setState(() {
      _chatHistory.add(_ChatMessage(text: question, isEmo: false));
      _fullEmoResponse = 'Hmm, sebentar ya...';
      _visibleEmoResponse = 'Hmm, sebentar ya...';
      _emoStatus = 'BERPIKIR...';
      _isSending = true;
      _isSpeaking = false;
      _controller.clear();
    });

    try {
      final aiResponse = await _aiManager.generateResponse(
        prompt: fullPrompt,
        chatHistory: history,
      );

      if (!mounted) return;
      setState(() {
        _chatHistory.add(_ChatMessage(text: aiResponse.text, isEmo: true));
      });
      await _speakAndAnimateText(aiResponse.text, autoSpeak: true);
    } catch (error) {
      if (!mounted) return;
      final errorMsg = error.toString().replaceAll('Exception: ', '');
      setState(() {
        _emoStatus = 'GANGGUAN KONEKSI';
        _chatHistory.add(
          _ChatMessage(text: errorMsg, isEmo: true, isError: true),
        );
      });
      _startTypewriterOnly(errorMsg, stepMs: 28);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleMicInput() async {
    if (_isSending) return;

    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
      if (_controller.text.trim().isNotEmpty) {
        await _sendMessage();
      }
      return;
    }

    if (!_speechAvailable) {
      _speechAvailable = await _speechToText.initialize();
    }

    if (!_speechAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Izin mikrofon belum aktif atau perangkat tidak mendukung STT.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    await _audioPlayer.stop();
    await _flutterTts.stop();
    setState(() {
      _isSpeaking = false;
      _isListening = true;
      _controller.clear();
    });

    await _speechToText.listen(
      listenOptions: SpeechListenOptions(localeId: 'id_ID'),
      onResult: (SpeechRecognitionResult result) {
        if (!mounted) return;
        setState(() {
          _controller.text = result.recognizedWords;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
        });
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          setState(() => _isListening = false);
          unawaited(_sendMessage(result.recognizedWords));
        }
      },
    );
  }

  void _speakGreeting() {
    final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
    final greeting = 'Halo! Aku ${emo['name']}. Ada kode yang ingin kita bahas?';
    unawaited(_speakAndAnimateText(greeting, autoSpeak: true));
  }

  Future<void> _showEmoPickerModal() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'PILIH TUTOR AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                for (final emo in emoCharacterList)
                  _characterChoice(emo, sheetContext),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _characterChoice(Map<String, dynamic> emo, BuildContext sheetContext) {
    final color = emo['color'] as Color;
    final imageAsset = emo['imageAsset'] as String;
    return ValueListenableBuilder<Map<String, dynamic>?>(
      valueListenable: selectedEmoCharacter,
      builder: (context, selected, child) {
        final isSelected = selected?['id'] == emo['id'];
        return Card(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isSelected ? color : Colors.white12),
          ),
          child: ListTile(
            dense: true,
            leading: SizedBox(
              width: 38,
              height: 42,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    Icon(emo['icon'] as IconData, color: color, size: 30),
              ),
            ),
            title: Text(
              emo['name'] as String,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              emo['role'] as String,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            trailing: isSelected
                ? Icon(Icons.check_circle_rounded, color: color)
                : null,
            onTap: () async {
              await saveSelectedEmo(emo);
              if (!sheetContext.mounted) return;
              Navigator.of(sheetContext).pop();
              _speakGreeting();
            },
          ),
        );
      },
    );
  }

  void _showChatHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.76,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.forum_rounded, color: _cyan),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'RIWAYAT PERCAKAPAN',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white12, height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _chatHistory.length,
                    itemBuilder: (context, index) =>
                        _historyMessage(_chatHistory[index]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _historyMessage(_ChatMessage message) {
    final color = message.isEmo ? _cyan : const Color(0xFFB388FF);
    return Align(
      alignment: message.isEmo ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.text,
          style: const TextStyle(color: Colors.white, height: 1.35),
        ),
      ),
    );
  }

  // ==========================================
  // LATAR BELAKANG PANGGUNG (SAMA DENGAN CHARACTER SCREEN)
  // ==========================================
  Widget _buildStageBackground(Color accentColor) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/backgrounds/05_main_menu.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/backgrounds/03_title_screen.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const ColoredBox(color: _navy),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.12,
              colors: [
                accentColor.withValues(alpha: 0.08),
                const Color(0xFF041226).withValues(alpha: 0.62),
                const Color(0xFF020914).withValues(alpha: 0.88),
              ],
            ),
          ),
        ),
        CustomPaint(painter: _CyberGridPainter(accentColor: accentColor)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      resizeToAvoidBottomInset: true,
      body: ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: selectedEmoCharacter,
        builder: (context, emo, child) {
          final currentEmo = emo ?? emoCharacterList.first;
          final accentColor = currentEmo['color'] as Color;

          return Stack(
            fit: StackFit.expand,
            children: [
              _buildStageBackground(accentColor),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopHud(currentEmo, accentColor),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          final h = constraints.maxHeight;
                          final robotSize = (h * 0.64).clamp(120.0, 250.0);

                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              // 1. PEDESTAL HOLOGRAM DI TENGAH BAWAH ROBOT
                              Positioned(
                                bottom: h * 0.05,
                                child: _buildHologramPedestal(
                                  accentColor,
                                  robotSize * 1.15,
                                ),
                              ),

                              // 2. ROBOT DI TENGAH LAYAR (MELAYANG LEMBUT)
                              Positioned(
                                bottom: h * 0.13,
                                child: GestureDetector(
                                  onTap: _speakGreeting,
                                  child: AnimatedBuilder(
                                    animation: _hoverController,
                                    builder: (context, child) {
                                      final dy = math.sin(
                                            _hoverController.value * math.pi,
                                          ) *
                                          -8.0;
                                      return Transform.translate(
                                        offset: Offset(0, dy),
                                        child: child,
                                      );
                                    },
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          width: robotSize * 0.9,
                                          height: robotSize * 0.9,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: accentColor.withValues(
                                                  alpha: _isSpeaking ? 0.34 : 0.18,
                                                ),
                                                blurRadius: _isSpeaking ? 44 : 28,
                                                spreadRadius: 4,
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(
                                          width: robotSize,
                                          height: robotSize,
                                          child: Image.asset(
                                            currentEmo['imageAsset'] as String,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) => Icon(
                                              currentEmo['icon'] as IconData,
                                              color: accentColor,
                                              size: robotSize * 0.72,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // 3. TEKS DIALOG HOLOGRAM MELAYANG TANPA BINGKAI (ATAS SAMPING KEPALA)
                              Positioned(
                                top: h * 0.04,
                                left: w * 0.56,
                                right: 24,
                                bottom: h * 0.24,
                                child: _buildFramelessFloatingDialogue(
                                  accentColor,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    _buildBottomInputDock(accentColor),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopHud(Map<String, dynamic> emo, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: _panel.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const Spacer(),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${(emo['name'] as String).toUpperCase()} TUTOR',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 1.4,
                    shadows: [
                      Shadow(
                        color: accentColor.withValues(alpha: 0.6),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _isListening ? Colors.redAccent : accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isListening ? 'MENDENGARKAN...' : _emoStatus,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            IconButton(
              tooltip: _isMuted ? 'Nyalakan suara' : 'Bisukan suara',
              onPressed: _toggleMute,
              icon: Icon(
                _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                color: _isMuted ? Colors.white54 : accentColor,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: 'Riwayat Percakapan',
              onPressed: _showChatHistory,
              icon: const Icon(
                Icons.history_rounded,
                color: Colors.white70,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: 'Ganti Karakter AI',
              onPressed: _showEmoPickerModal,
              icon: Icon(
                Icons.swap_horiz_rounded,
                color: accentColor,
                size: 21,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHologramPedestal(Color accentColor, double width) {
    return Container(
      width: width,
      height: width * 0.24,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.elliptical(width, width * 0.24)),
        gradient: RadialGradient(
          colors: [
            accentColor.withValues(alpha: 0.45),
            accentColor.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.35),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TEKS JAWABAN MELAYANG TANPA FRAME (FRAMELESS HOLOGRAM)
  // ==========================================
  Widget _buildFramelessFloatingDialogue(Color accentColor) {
    return GestureDetector(
      onTap: () => unawaited(_speakAndAnimateText(_fullEmoResponse)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Gelombang suara indikator saat robot berbicara
          Row(
            children: [
              _buildSoundWaveIndicator(accentColor),
              const SizedBox(width: 8),
              if (_isSending)
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accentColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Teks melayang bebas di udara tanpa kotak/border
          Flexible(
            child: SingleChildScrollView(
              controller: _dialogueScrollController,
              child: Text(
                _visibleEmoResponse,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                  shadows: [
                    const Shadow(
                      color: Colors.black,
                      blurRadius: 12,
                      offset: Offset(0, 2),
                    ),
                    Shadow(
                      color: accentColor.withValues(alpha: 0.72),
                      blurRadius: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundWaveIndicator(Color accentColor) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (i) {
            final phase = (_waveController.value * 2 * math.pi) + (i * 0.9);
            final barHeight = _isSpeaking
                ? 5.0 + (math.sin(phase).abs() * 11.0)
                : 4.0;
            return Container(
              width: 3,
              height: barHeight,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: _isSpeaking
                    ? accentColor
                    : accentColor.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(3),
                boxShadow: _isSpeaking
                    ? [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.7),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildBottomInputDock(Color accentColor) {
    final maxBarWidth = math.min(MediaQuery.sizeOf(context).width * 0.68, 560.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Center(
        child: Container(
          width: maxBarWidth,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: _panel.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: _isListening
                  ? Colors.redAccent
                  : accentColor.withValues(alpha: 0.45),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: (_isListening ? Colors.redAccent : accentColor)
                    .withValues(alpha: 0.18),
                blurRadius: 18,
              ),
            ],
          ),
          child: Row(
            children: [
              // Tombol Mikrofon (Voice Input)
              GestureDetector(
                onTap: _toggleMicInput,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening
                        ? Colors.redAccent
                        : accentColor.withValues(alpha: 0.2),
                    border: Border.all(
                      color: _isListening ? Colors.redAccent : accentColor,
                    ),
                  ),
                  child: Icon(
                    _isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                    color: _isListening ? Colors.white : accentColor,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Kolom Ketik Pertanyaan
              Expanded(
                child: TextField(
                  controller: _controller,
                  readOnly: _isSending,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: _isListening
                        ? 'Silakan bicara sekarang...'
                        : 'Tanyakan sesuatu pada AI Tutor...',
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Tombol Kirim
              GestureDetector(
                onTap: _isSending ? null : () => _sendMessage(),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [accentColor, const Color(0xFF7C4DFF)],
                    ),
                  ),
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isEmo,
    this.isError = false,
  });

  final String text;
  final bool isEmo;
  final bool isError;
}

class _CyberGridPainter extends CustomPainter {
  final Color accentColor;
  const _CyberGridPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withValues(alpha: 0.05)
      ..strokeWidth = 1;

    const step = 42.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberGridPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
