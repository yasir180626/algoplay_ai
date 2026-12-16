import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class GeminiChatException implements Exception {
  const GeminiChatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GeminiChatService {
  GeminiChatService({
    http.Client? client,
    String? apiKey,
    String? model,
    String? ttsModel,
  })  : _client = client ?? http.Client(),
        _explicitApiKey = apiKey,
        _explicitModel = model,
        _explicitTtsModel = ttsModel;

  static const String prefKeyApiKey = 'gemini_api_key_override';
  static const String prefKeyModel = 'gemini_model_override';

  static const String _defaultModel = 'gemini-3.8-flash';
  static const String _defaultTtsModel = 'gemini-2.5-flash-preview-tts';

  final http.Client _client;
  String? _explicitApiKey;
  String? _explicitModel;
  String? _explicitTtsModel;

  String? _cachedApiKey;
  String? _cachedModel;

  static bool _isPlaceholderKey(String key) {
    final k = key.trim();
    return k.isEmpty ||
        k == 'YOUR_GEMINI_API_KEY' ||
        k == 'PASTE_KEY_HERE' ||
        k == 'YOUR_API_KEY' ||
        k == 'PASTE_A_NEW_ROTATED_API_KEY_HERE';
  }

  /// Mengambil API Key secara bertahap dari:
  /// 1. Konfigurasi eksplisit
  /// 2. Compile-time environment (--dart-define / --dart-define-from-file)
  /// 3. SharedPreferences (disimpan dari in-app dialog)
  /// 4. File lokal `gemini.env.json` atau `assets/gemini.env.json`
  /// 5. Asset bundle `assets/gemini.env.json` (dipaketkan ke dalam APK Android)
  Future<String> getApiKey() async {
    if (_explicitApiKey != null && !_isPlaceholderKey(_explicitApiKey!)) {
      return _explicitApiKey!.trim();
    }
    if (_cachedApiKey != null && !_isPlaceholderKey(_cachedApiKey!)) {
      return _cachedApiKey!;
    }

    // 1. Compile-time flag (--dart-define / --dart-define-from-file)
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (!_isPlaceholderKey(envKey)) {
      _cachedApiKey = envKey.trim();
      return _cachedApiKey!;
    }

    // 2. SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefKeyApiKey);
      if (saved != null && !_isPlaceholderKey(saved)) {
        _cachedApiKey = saved.trim();
        return _cachedApiKey!;
      }
    } catch (_) {}

    // 3. File lokal gemini.env.json (desktop / dev runtime)
    if (!kIsWeb) {
      for (final path in ['gemini.env.json', 'assets/gemini.env.json']) {
        try {
          final file = File(path);
          if (await file.exists()) {
            final content = await file.readAsString();
            final parsed = jsonDecode(content);
            if (parsed is Map && parsed['GEMINI_API_KEY'] is String) {
              final key = (parsed['GEMINI_API_KEY'] as String).trim();
              if (!_isPlaceholderKey(key)) {
                _cachedApiKey = key;
                return _cachedApiKey!;
              }
            }
          }
        } catch (_) {}
      }
    }

    // 4. Asset bundle (khusus aplikasi Android / iOS saat dijalankan dari APK)
    for (final assetPath in ['assets/gemini.env.json', 'gemini.env.json']) {
      try {
        final assetContent = await rootBundle.loadString(assetPath);
        final parsed = jsonDecode(assetContent);
        if (parsed is Map && parsed['GEMINI_API_KEY'] is String) {
          final key = (parsed['GEMINI_API_KEY'] as String).trim();
          if (!_isPlaceholderKey(key)) {
            _cachedApiKey = key;
            return _cachedApiKey!;
          }
        }
      } catch (_) {}
    }

    return '';
  }

  /// Mengambil nama model yang aktif dengan pemetaan otomatis jika model lama sudah usang
  Future<String> getModel() async {
    if (_explicitModel != null && _explicitModel!.trim().isNotEmpty) {
      return _sanitizeModelName(_explicitModel!.trim());
    }
    if (_cachedModel != null && _cachedModel!.isNotEmpty) {
      return _cachedModel!;
    }

    // 1. Compile-time flag
    const envModel = String.fromEnvironment('GEMINI_MODEL');
    if (envModel.trim().isNotEmpty) {
      _cachedModel = _sanitizeModelName(envModel.trim());
      return _cachedModel!;
    }

    // 2. SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefKeyModel);
      if (saved != null && saved.trim().isNotEmpty) {
        _cachedModel = _sanitizeModelName(saved.trim());
        return _cachedModel!;
      }
    } catch (_) {}

    // 3. File lokal gemini.env.json
    if (!kIsWeb) {
      for (final path in ['gemini.env.json', 'assets/gemini.env.json']) {
        try {
          final file = File(path);
          if (await file.exists()) {
            final content = await file.readAsString();
            final parsed = jsonDecode(content);
            if (parsed is Map && parsed['GEMINI_MODEL'] is String) {
              final m = (parsed['GEMINI_MODEL'] as String).trim();
              if (m.isNotEmpty) {
                _cachedModel = _sanitizeModelName(m);
                return _cachedModel!;
              }
            }
          }
        } catch (_) {}
      }
    }

    // 4. Asset bundle
    for (final assetPath in ['assets/gemini.env.json', 'gemini.env.json']) {
      try {
        final assetContent = await rootBundle.loadString(assetPath);
        final parsed = jsonDecode(assetContent);
        if (parsed is Map && parsed['GEMINI_MODEL'] is String) {
          final m = (parsed['GEMINI_MODEL'] as String).trim();
          if (m.isNotEmpty) {
            _cachedModel = _sanitizeModelName(m);
            return _cachedModel!;
          }
        }
      } catch (_) {}
    }

    _cachedModel = _defaultModel;
    return _cachedModel!;
  }

  /// Model gemini-2.5-flash sudah deprecated oleh Google. Alihkan otomatis ke gemini-3.8-flash.
  static String _sanitizeModelName(String raw) {
    if (raw == 'gemini-2.5-flash' || raw == 'gemini-2.5-flash-preview') {
      return 'gemini-3.8-flash';
    }
    return raw;
  }

  /// Simpan API key baru ke SharedPreferences dan cache
  Future<void> saveApiKey(String newKey) async {
    final clean = newKey.trim();
    _cachedApiKey = clean;
    _explicitApiKey = clean;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefKeyApiKey, clean);
    } catch (_) {}
  }

  /// Mendapatkan versi masked API Key untuk indikator status (contoh: AQ.Ab8...uug)
  Future<String> getMaskedApiKey() async {
    final key = await getApiKey();
    if (key.isEmpty) return 'Belum Dikonfigurasi';
    if (key.length <= 8) return '****';
    return '${key.substring(0, 6)}...${key.substring(key.length - 4)}';
  }

  /// Mengirim pesan ke Gemini dengan history yang sudah divalidasi
  Future<String> sendMessage({
    required String question,
    required String characterName,
    required String personality,
    required List<Map<String, String>> history,
  }) async {
    final apiKey = await getApiKey();
    if (apiKey.isEmpty) {
      throw const GeminiChatException(
        'Kunci API Gemini belum dikonfigurasi. Masukkan API key di gemini.env.json atau klik ikon kunci di atas.',
      );
    }

    final model = await getModel();

    // Susun riwayat percakapan yang valid (alternating user -> model -> user)
    final contents =
        _buildValidContents(history: history, currentQuestion: question);

    final systemPrompt =
        'Kamu adalah $characterName, tutor AI pintar di aplikasi pembelajaran algoritma "AlgoPlay". '
        'Kepribadianmu $personality. Jawab dalam bahasa Indonesia dengan ramah, komunikatif, mendidik, '
        'jelas, dan ringkas. Berikan penjelasan algoritma langkah-demi-langkah dengan contoh mudah dipahami.';

    final requestBody = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 1024,
      },
    });

    // Coba model terpilih, jika 404 (model tidak tersedia), coba fallback model
    final candidateModels = [
      model,
      if (model != 'gemini-3.8-flash') 'gemini-3.8-flash',
      if (model != 'gemini-1.5-flash') 'gemini-1.5-flash',
    ];

    String? lastErrorMessage;

    for (final currentModel in candidateModels) {
      try {
        final result = await _performGenerateContent(
          model: currentModel,
          apiKey: apiKey,
          requestBody: requestBody,
        );
        return result;
      } on GeminiChatException catch (e) {
        lastErrorMessage = e.message;
        // Hanya coba fallback jika model tidak ditemukan (404)
        if (!e.message.contains('tidak ditemukan') &&
            !e.message.contains('404')) {
          rethrow;
        }
      }
    }

    throw GeminiChatException(
      lastErrorMessage ?? 'EMO tidak dapat terhubung ke Gemini.',
    );
  }

  Future<String> _performGenerateContent({
    required String model,
    required String apiKey,
    required String requestBody,
  }) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/${Uri.encodeComponent(model)}:generateContent',
    );

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: requestBody,
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const GeminiChatException(
        'Koneksi ke Gemini terlalu lama (timeout). Periksa jaringan lalu coba lagi.',
      );
    } on http.ClientException {
      throw const GeminiChatException(
        'EMO tidak dapat terhubung ke server Gemini. Periksa koneksi internet perangkat.',
      );
    } catch (e) {
      throw GeminiChatException('Gagal mengirim pesan: $e');
    }

    final Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid Gemini response');
      }
      payload = decoded;
    } on FormatException {
      throw const GeminiChatException(
        'Gemini mengirim respons format tidak valid. Coba lagi nanti.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GeminiChatException(
        _errorMessage(response.statusCode, payload, model: model),
      );
    }

    final candidates = payload['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final content = candidates.first['content'];
      final parts = content is Map<String, dynamic> ? content['parts'] : null;
      if (parts is List) {
        final text = parts
            .whereType<Map<String, dynamic>>()
            .map((part) => part['text'])
            .whereType<String>()
            .join('\n')
            .trim();
        if (text.isNotEmpty) return text;
      }
    }

    throw const GeminiChatException(
      'EMO belum dapat menghasilkan jawaban untuk pesan ini. Coba tanyakan dengan kalimat lain.',
    );
  }

  /// Membangun daftar `contents` yang mematuhi aturan ketat Gemini API:
  /// 1. Elemen pertama harus bertipe 'user'.
  /// 2. Role harus bergantian secara teratur (user -> model -> user).
  List<Map<String, dynamic>> _buildValidContents({
    required List<Map<String, String>> history,
    required String currentQuestion,
  }) {
    final validHistory = <Map<String, dynamic>>[];

    for (final item in history) {
      final role = item['role'] ?? 'user';
      final text = (item['text'] ?? '').trim();
      if (text.isEmpty) continue;

      // Gemini API mengharuskan pesan pertama adalah 'user'
      if (validHistory.isEmpty && role != 'user') {
        continue;
      }

      // Jika role sama dengan role sebelumnya, gabungkan text-nya
      if (validHistory.isNotEmpty && validHistory.last['role'] == role) {
        final parts = validHistory.last['parts'] as List;
        parts.add({'text': text});
      } else {
        validHistory.add({
          'role': role,
          'parts': [
            {'text': text},
          ],
        });
      }
    }

    // Tambahkan pertanyaan saat ini
    if (validHistory.isNotEmpty && validHistory.last['role'] == 'user') {
      final parts = validHistory.last['parts'] as List;
      parts.add({'text': currentQuestion});
    } else {
      validHistory.add({
        'role': 'user',
        'parts': [
          {'text': currentQuestion},
        ],
      });
    }

    return validHistory;
  }

  /// Sintesis suara neural EMO menggunakan Gemini TTS
  Future<Uint8List> synthesizeSpeech({
    required String text,
    required String personality,
    String voice = 'Aoede',
  }) async {
    final apiKey = await getApiKey();
    if (apiKey.isEmpty) {
      throw const GeminiChatException('Kunci API belum tersedia untuk suara.');
    }

    final ttsModel = _explicitTtsModel ?? _defaultTtsModel;
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/${Uri.encodeComponent(ttsModel)}:generateContent',
    );

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          'Bacakan teks berikut dalam bahasa Indonesia dengan nada $personality, lembut, alami, dan ramah seperti teman belajar:\n$text',
                    },
                  ],
                },
              ],
              'generationConfig': {
                'responseModalities': ['AUDIO'],
                'speechConfig': {
                  'voiceConfig': {
                    'prebuiltVoiceConfig': {
                      'voiceName': voice,
                    },
                  },
                },
              },
            }),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const GeminiChatException('Pembuatan suara EMO terlalu lama.');
    } on http.ClientException {
      throw const GeminiChatException(
          'Tidak dapat terhubung ke layanan suara.');
    } catch (e) {
      throw GeminiChatException('Gagal memproses suara: $e');
    }

    final payload = _decodeResponse(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GeminiChatException(
        _errorMessage(response.statusCode, payload, model: ttsModel),
      );
    }

    final candidates = payload['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final parts = candidates.first['content']?['parts'];
      if (parts is List) {
        for (final part in parts) {
          final inlineData = part is Map ? part['inlineData'] : null;
          final base64Audio = inlineData is Map ? inlineData['data'] : null;
          if (base64Audio is String && base64Audio.isNotEmpty) {
            final rawBytes = base64Decode(base64Audio);
            return _ensureWavHeader(Uint8List.fromList(rawBytes));
          }
        }
      }
    }

    throw const GeminiChatException('Gemini belum mengirim data audio.');
  }

  /// Membungkus PCM 24kHz 16-bit mono dari Gemini dengan header RIFF/WAV
  Uint8List _ensureWavHeader(Uint8List audioBytes) {
    if (audioBytes.length >= 4 &&
        audioBytes[0] == 0x52 &&
        audioBytes[1] == 0x49 &&
        audioBytes[2] == 0x46 &&
        audioBytes[3] == 0x46) {
      return audioBytes;
    }

    const sampleRate = 24000;
    const numChannels = 1;
    const bitsPerSample = 16;
    const byteRate = sampleRate * numChannels * (bitsPerSample ~/ 8);
    const blockAlign = numChannels * (bitsPerSample ~/ 8);
    final dataLength = audioBytes.length;
    final fileSize = 36 + dataLength;

    final header = ByteData(44);
    header.setUint32(0, 0x52494646, Endian.big);
    header.setUint32(4, fileSize, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big);
    header.setUint32(12, 0x666d7420, Endian.big);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    header.setUint32(36, 0x64617461, Endian.big);
    header.setUint32(40, dataLength, Endian.little);

    final wavBytes = Uint8List(44 + dataLength);
    wavBytes.setRange(0, 44, header.buffer.asUint8List());
    wavBytes.setRange(44, 44 + dataLength, audioBytes);
    return wavBytes;
  }

  Map<String, dynamic> _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      throw const GeminiChatException('Format respons server tidak valid.');
    }
    throw const GeminiChatException('Format respons server tidak valid.');
  }

  String _errorMessage(
    int statusCode,
    Map<String, dynamic> payload, {
    required String model,
  }) {
    final error = payload['error'];
    final detail = error is Map<String, dynamic> ? error['message'] : null;
    switch (statusCode) {
      case 400:
        return 'Format permintaan Gemini tidak valid${_detailSuffix(detail)}';
      case 403:
        return 'Kunci API Gemini tidak valid atau kuota ditolak. Periksa API key Anda.';
      case 404:
        return 'Model Gemini "$model" tidak ditemukan (404). Silakan gunakan gemini-3.8-flash.';
      case 429:
        return 'Batas kuota Gemini tercapai (Rate limit). Tunggu beberapa saat lalu coba lagi.';
      default:
        if (statusCode >= 500) {
          return 'Layanan server Gemini sedang sibuk. Coba lagi beberapa saat.';
        }
        return 'Permintaan gagal (HTTP $statusCode)${_detailSuffix(detail)}';
    }
  }

  String _detailSuffix(Object? detail) {
    if (detail is String && detail.isNotEmpty) return ': $detail';
    return '';
  }

  void close() => _client.close();
}
