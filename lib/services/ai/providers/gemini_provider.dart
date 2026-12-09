import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../ai_provider.dart';

class GeminiProvider implements AIProvider {
  @override
  final String id = 'gemini';
  @override
  final String name = 'Google Gemini';
  @override
  final bool isEnabled;
  @override
  final String apiKey;
  @override
  final String selectedModel;

  GeminiProvider({
    required this.apiKey,
    required this.selectedModel,
    this.isEnabled = true,
  });

  @override
  Future<AIResponse> generateResponse({
    required String prompt,
    List<Map<String, String>>? chatHistory,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (!isEnabled || apiKey.isEmpty) {
      throw AIProviderException(
        message: 'Gemini Provider dinonaktifkan atau API Key belum diisi.',
        kind: AIErrorKind.disabled,
        providerName: name,
      );
    }

    final Stopwatch stopwatch = Stopwatch()..start();
    final modelName = selectedModel.isNotEmpty ? selectedModel : 'gemini-1.5-flash';
    final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey');

    // Bangun contents: Gemini API menggunakan role 'user'/'model' dengan 'parts'
    final List<Map<String, dynamic>> contents = [];
    if (chatHistory != null) {
      for (final msg in chatHistory) {
        final role = msg['role'] == 'assistant' ? 'model' : (msg['role'] ?? 'user');
        final content = msg['content'] ?? '';
        if (content.isNotEmpty) {
          contents.add({
            'role': role,
            'parts': [{'text': content}],
          });
        }
      }
    }
    contents.add({
      'role': 'user',
      'parts': [{'text': prompt}],
    });

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'contents': contents}),
          )
          .timeout(timeout);

      stopwatch.stop();

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text =
            data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '';
        final usage = data['usageMetadata'] as Map<String, dynamic>?;

        return AIResponse(
          text: text,
          providerName: name,
          modelUsed: modelName,
          promptTokens: usage?['promptTokenCount'] as int?,
          completionTokens: usage?['candidatesTokenCount'] as int?,
          totalTokens: usage?['totalTokenCount'] as int?,
          executionTime: stopwatch.elapsed,
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AIProviderException(
          message: 'API Key Gemini tidak valid atau tidak memiliki akses.',
          kind: AIErrorKind.authentication,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else if (response.statusCode == 429 || response.statusCode >= 500) {
        throw AIProviderException(
          message: 'Gemini sedang sibuk / Rate Limit Exceeded.',
          kind: AIErrorKind.recoverable,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else {
        // Periksa apakah model tidak ditemukan (404) → coba model default
        final body = response.body;
        throw AIProviderException(
          message: 'Request Gemini gagal (${response.statusCode}): $body',
          kind: response.statusCode == 404
              ? AIErrorKind.invalidRequest
              : AIErrorKind.invalidRequest,
          providerName: name,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw AIProviderException(
        message: 'Koneksi ke Gemini mengalami timeout.',
        kind: AIErrorKind.recoverable,
        providerName: name,
      );
    } catch (e) {
      if (e is AIProviderException) rethrow;
      throw AIProviderException(
        message: 'Gangguan jaringan saat menghubungi Gemini: $e',
        kind: AIErrorKind.recoverable,
        providerName: name,
      );
    }
  }

  @override
  Future<bool> testConnection() async {
    try {
      final res = await generateResponse(
        prompt: 'Hai EMO!',
        timeout: const Duration(seconds: 10),
      );
      return res.text.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
