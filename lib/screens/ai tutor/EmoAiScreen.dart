import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../services/ai/ai_provider_manager.dart';
import '../../services/gemini_chat_service.dart';
import '../../utils/fullscreen_helper.dart';
import 'emo_state.dart';

class EmoAiScreen extends StatefulWidget {
  const EmoAiScreen({super.key});

  @override
  State<EmoAiScreen> createState() => _EmoAiScreenState();
}

class _EmoAiScreenState extends State<EmoAiScreen> {
  static const Color _navy = Color(0xFF071426);
  static const Color _panel = Color(0xFF10243B);
  static const Color _cyan = Color(0xFF00D9FF);

  final TextEditingController _controller = TextEditingController();
  final AIProviderManager _aiManager = AIProviderManager();
  final GeminiChatService _chatService = GeminiChatService(); // TTS saja
  final AudioPlayer _audioPlayer = AudioPlayer();
  late final StreamSubscription<void> _audioCompleteSubscription;
  final List<_ChatMessage> _chatHistory = [
    const _ChatMessage(
      text: 'Halo Coder! Klik aku atau ketik pertanyaanmu di bawah ya!',
      isEmo: true,
    ),
  ];

  String _latestEmoResponse =
      'Halo Coder! Klik aku atau ketik pertanyaanmu di bawah ya!';
  String _emoEmotion = '😄 Ceria';
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _isSending = false;
  bool _textOnly = false;
  Timer? _listeningTimer;
  String? _lastActiveProvider;

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
    loadSelectedEmo();
    _audioCompleteSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  @override
  void dispose() {
    _listeningTimer?.cancel();
    _audioCompleteSubscription.cancel();
    _controller.dispose();
    _chatService.close();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _sendMessage([String? customText]) async {
    final question = (customText ?? _controller.text).trim();
    if (question.isEmpty || _isSending) return;

    final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
    final characterName = emo['name'] as String;
    final personality = emo['personality'] as String;

    // Susun riwayat chat sebagai List<Map<String,String>> dengan format OpenAI-compat
    final history = _chatHistory
        .where((m) => !m.isError)
        .skip(1) // skip pesan sambutan awal
        .map((m) => {
              'role': m.isEmo ? 'assistant' : 'user',
              'content': m.text,
            })
        .toList()
        .reversed
        .take(12)
        .toList()
        .reversed
        .toList();

    // Buat prompt dengan system context tentang karakter EMO
    final fullPrompt =
        'Kamu adalah $characterName, tutor AI di aplikasi AlgoPlay. '
        'Kepribadianmu $personality. Jawab dalam bahasa Indonesia dengan ramah, '
        'jelas, ringkas, dan mendukung pembelajaran algoritma serta pemrograman. '
        'Pertanyaan pengguna: $question';

    setState(() {
      _chatHistory.add(_ChatMessage(text: question, isEmo: false));
      _latestEmoResponse = 'EMO sedang berpikir... 🤔';
      _emoEmotion = '🧠 Sedang menjawab';
      _isSending = true;
      _controller.clear();
    });

    try {
      final aiResponse = await _aiManager.generateResponse(
        prompt: fullPrompt,
        chatHistory: history,
      );

      if (!mounted) return;
      setState(() {
        _latestEmoResponse = aiResponse.text;
        _emoEmotion = '✨ Siap membantu';
        _lastActiveProvider = aiResponse.providerName;
        _chatHistory.add(_ChatMessage(text: aiResponse.text, isEmo: true));
      });
    } catch (error, stackTrace) {
      debugPrint('EMO AI gagal: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      final errorMsg = error.toString().replaceAll('Exception: ', '');
      setState(() {
        _latestEmoResponse = errorMsg;
        _emoEmotion = '⚠️ Koneksi AI';
        _chatHistory.add(
          _ChatMessage(text: errorMsg, isEmo: true, isError: true),
        );
      });
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _speakText(String text) async {
    if (_isSpeaking || text.trim().isEmpty) return;
    final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
    setState(() {
      _textOnly = false;
      _isSpeaking = true;
    });

    try {
      final audio = await _chatService.synthesizeSpeech(
        text: text,
        personality: emo['personality'] as String,
      );
      if (!mounted) return;
      await _audioPlayer.play(BytesSource(audio, mimeType: 'audio/wav'));
    } on GeminiChatException catch (error) {
      if (!mounted) return;
      setState(() => _isSpeaking = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error, stackTrace) {
      debugPrint('Pemutaran suara EMO gagal: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _isSpeaking = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Suara EMO gagal diputar. Silakan coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _speakGreeting() {
    final emo = selectedEmoCharacter.value ?? emoCharacterList.first;
    _speakText('Halo! Aku ${emo['name']}, senang bertemu denganmu!');
  }

  void _setTextOnly() {
    setState(() {
      _textOnly = true;
      _isSpeaking = false;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Mode teks saja aktif. Jawaban EMO tetap tampil di sini.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _toggleMicInput() {
    if (_isListening) {
      _listeningTimer?.cancel();
      setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            '🎙️ Mode simulasi suara aktif. EMO akan menerima contoh pertanyaan.',
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );

    _listeningTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || !_isListening) return;
      setState(() => _isListening = false);
      _sendMessage('Bagaimana cara belajar algoritma dengan cepat?');
    });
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
                const SizedBox(height: 14),
                const Text(
                  'PILIH KARAKTER EMO AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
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
          color: isSelected ? color.withOpacity(0.12) : Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isSelected ? color : Colors.white12),
          ),
          child: ListTile(
            leading: SizedBox(
              width: 42,
              height: 48,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(emo['icon'] as IconData, color: color, size: 34),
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
              try {
                await saveSelectedEmo(emo);
                if (!sheetContext.mounted) return;
                Navigator.of(sheetContext).pop();
              } catch (error, stackTrace) {
                debugPrint('Gagal menyimpan karakter EMO: $error');
                debugPrintStack(stackTrace: stackTrace);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Karakter EMO gagal disimpan. Coba lagi.'),
                  ),
                );
              }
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
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 8, 10),
                  child: Row(
                    children: [
                      const Icon(Icons.forum_rounded, color: _cyan),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'RIWAYAT CHAT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup riwayat',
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
          color: color.withOpacity(0.12),
          border: Border.all(color: color.withOpacity(0.55)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.text,
          style: const TextStyle(color: Colors.white, height: 1.35),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_navy, Color(0xFF0A1D35), Color(0xFF10183A)],
          ),
        ),
        child: SafeArea(
          child: ValueListenableBuilder<Map<String, dynamic>?>(
            valueListenable: selectedEmoCharacter,
            builder: (context, emo, child) {
              final currentEmo = emo ?? emoCharacterList.first;
              final color = currentEmo['color'] as Color;
              return Column(
                children: [
                  _topBar(currentEmo, color),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isShort = constraints.maxHeight < 330;
                        final compactWidth = constraints.maxWidth < 520;
                        final characterWidth = compactWidth
                            ? constraints.maxWidth * 0.36
                            : constraints.maxWidth * 0.42;
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compactWidth ? 10 : 22,
                            vertical: isShort ? 4 : 12,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: characterWidth,
                                child: _characterStage(
                                  currentEmo,
                                  color,
                                  constraints.maxHeight,
                                  isShort,
                                ),
                              ),
                              SizedBox(width: compactWidth ? 10 : 18),
                              Expanded(
                                child: _speechPanel(
                                  color,
                                  compactWidth,
                                  isShort,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  _inputArea(
                    color,
                    compactWidth: MediaQuery.sizeOf(context).width < 520,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _topBar(Map<String, dynamic> emo, Color color) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.92),
        border: const Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
          const Icon(Icons.auto_awesome_rounded, color: _cyan, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'EMO AI · ${emo['name']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Riwayat Chat',
            onPressed: _showChatHistory,
            icon: const Icon(Icons.history_rounded, color: Colors.white70),
          ),
          const SizedBox(width: 4),
          ElevatedButton.icon(
            onPressed: _showEmoPickerModal,
            icon: const Icon(Icons.swap_horiz_rounded, size: 17),
            label: const Text('Ganti EMO'),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: _navy,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _characterStage(
    Map<String, dynamic> emo,
    Color color,
    double availableHeight,
    bool isShort,
  ) {
    final imageHeight = (availableHeight * (isShort ? 0.72 : 0.88))
        .clamp(100.0, 420.0)
        .toDouble();
    return GestureDetector(
      onTap: _speakGreeting,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Center(
              child: Container(
                constraints: BoxConstraints(maxHeight: imageHeight),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 34,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Image.asset(
                  emo['imageAsset'] as String,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    emo['icon'] as IconData,
                    color: color,
                    size: imageHeight * 0.62,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.13),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Text(
              _emoEmotion,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: isShort ? 10 : 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Ketuk EMO untuk menyapa',
            style: TextStyle(
              color: Colors.white.withOpacity(0.55),
              fontSize: isShort ? 9 : 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _speechPanel(Color color, bool compactWidth, bool isShort) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.chat_bubble_rounded, color: color, size: 17),
            const SizedBox(width: 6),
            Text(
              'PESAN EMO',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: compactWidth ? 10 : 12,
                letterSpacing: 1,
              ),
            ),
            const Spacer(),
            if (_isSending)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Menghubungkan AI...',
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            if (_textOnly)
              const Icon(
                Icons.subtitles_rounded,
                color: Colors.white54,
                size: 17,
              ),
          ],
        ),
        SizedBox(height: isShort ? 6 : 10),
        Flexible(
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(isShort ? 10 : (compactWidth ? 12 : 18)),
            decoration: BoxDecoration(
              color: _panel.withOpacity(0.9),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.75), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.09),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Text(
                _latestEmoResponse,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compactWidth ? 12 : 15,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: isShort ? 6 : 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => _speakText(_latestEmoResponse),
              icon: Icon(
                _isSpeaking
                    ? Icons.volume_up_rounded
                    : Icons.play_arrow_rounded,
                size: 16,
              ),
              label: const Text('Putar Suara 🔊'),
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withOpacity(0.55)),
                padding: EdgeInsets.symmetric(
                  horizontal: compactWidth ? 8 : 12,
                  vertical: 7,
                ),
                textStyle: TextStyle(fontSize: compactWidth ? 10 : 12),
              ),
            ),
            TextButton.icon(
              onPressed: _setTextOnly,
              icon: const Icon(Icons.text_fields_rounded, size: 16),
              label: const Text('Teks Saja 💬'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                textStyle: TextStyle(fontSize: compactWidth ? 10 : 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _inputArea(Color color, {required bool compactWidth}) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        compactWidth ? 6 : 14,
        7,
        compactWidth ? 6 : 14,
        7,
      ),
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.96),
        border: const Border(top: BorderSide(color: Colors.white10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: _isListening ? 'Hentikan mikrofon' : 'Tanya dengan suara',
            onPressed: _isSending ? null : _toggleMicInput,
            icon: Icon(
              _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
              color: _isListening ? Colors.redAccent : color,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              readOnly: _isSending,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: _isSending
                    ? 'EMO sedang memproses jawaban...'
                    : (_isListening
                        ? 'Mendengarkan (simulasi)...'
                        : 'Ketik pertanyaan untuk EMO...'),
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                filled: true,
                fillColor: _navy,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          IconButton.filled(
            tooltip: _isSending ? 'Sedang memproses...' : 'Kirim',
            onPressed: _isSending ? null : () => _sendMessage(),
            style: IconButton.styleFrom(
              backgroundColor: color,
              foregroundColor: _navy,
            ),
            icon: _isSending
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(_navy),
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 19),
          ),
        ],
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
