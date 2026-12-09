import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../ai_provider.dart';

class OpenRouterProvider implements AIProvider {
  @override
  final String id = 'openrouter';
  @override
  final String name = 'OpenRouter';
  @override
  final bool isEnabled;
  @override
  final String apiKey;
  @override
  final String selectedModel;

  OpenRouterProvider({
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
        message: 'OpenRouter Provider dinonaktifkan atau API Key belum diisi.',
        kind: AIErrorKind.disabled,
        providerName: name,
      );
    }

    final Stopwatch stopwatch = Stopwatch()..start();
    final url = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

    final List<Map<String, String>> messages = [];
    if (chatHistory != null) {
      messages.addAll(chatHistory);
    }
    messages.add({'role': 'user', 'content': prompt});

    // OpenRouter mendukung 'models' array untuk internal fallback antar model.
    // Gunakan selectedModel sebagai primary. Jika tidak diisi, gunakan model gratis.
    final primaryModel =
        selectedModel.isNotEmpty ? selectedModel : 'liquid/lfm-3b';

    // Daftar fallback internal OpenRouter (diproses oleh OpenRouter, bukan AlgoPlay)
    final List<String> fallbackModels = [
      primaryModel,
      if (primaryModel != 'liquid/lfm-3b') 'liquid/lfm-3b',
      if (primaryModel != 'openai/gpt-4o-mini') 'openai/gpt-4o-mini',
    ];

    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
              'HTTP-Referer': 'https://algoplay.ai',
              'X-Title': 'AlgoPlay AI Tutor',
            },
            body: jsonEncode({
              // Gunakan 'models' (array) agar OpenRouter mengelola fallback internal-nya
              'models': fallbackModels,
              'messages': messages,
            }),
          )
          .timeout(timeout);

      stopwatch.stop();

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text =
            data['choices']?[0]?['message']?['content'] as String? ?? '';
        final modelUsed = data['model'] as String? ?? primaryModel;
        final usage = data['usage'] as Map<String, dynamic>?;

        return AIResponse(
          text: text,
          providerName: modelUsed != primaryModel
              ? '$name (routed→$modelUsed)'
              : name,
          modelUsed: modelUsed,
          promptTokens: usage?['prompt_tokens'] as int?,
          completionTokens: usage?['completion_tokens'] as int?,
          totalTokens: usage?['total_tokens'] as int?,
          executionTime: stopwatch.elapsed,
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AIProviderException(
          message: 'API Key OpenRouter tidak sah.',
          kind: AIErrorKind.authentication,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else if (response.statusCode == 429 || response.statusCode >= 500) {
        throw AIProviderException(
          message: 'Seluruh provider internal OpenRouter sedang sibuk.',
          kind: AIErrorKind.recoverable,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else {
        throw AIProviderException(
          message: 'OpenRouter Request gagal (${response.statusCode}): ${response.body}',
          kind: AIErrorKind.invalidRequest,
          providerName: name,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw AIProviderException(
        message: 'OpenRouter timeout — semua model internal telah dicoba.',
        kind: AIErrorKind.recoverable,
        providerName: name,
      );
    } catch (e) {
      if (e is AIProviderException) rethrow;
      throw AIProviderException(
        message: 'OpenRouter Network Error: $e',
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
