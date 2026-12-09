import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../ai_provider.dart';

class DeepSeekProvider implements AIProvider {
  @override
  final String id = 'deepseek';
  @override
  final String name = 'DeepSeek AI';
  @override
  final bool isEnabled;
  @override
  final String apiKey;
  @override
  final String selectedModel;

  DeepSeekProvider({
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
        message: 'DeepSeek Provider dinonaktifkan atau API Key belum diisi.',
        kind: AIErrorKind.disabled,
        providerName: name,
      );
    }

    final Stopwatch stopwatch = Stopwatch()..start();
    final modelName = selectedModel.isNotEmpty ? selectedModel : 'deepseek-chat';
    final url = Uri.parse('https://api.deepseek.com/chat/completions');

    final List<Map<String, String>> messages = [];
    if (chatHistory != null) {
      messages.addAll(chatHistory);
    }
    messages.add({'role': 'user', 'content': prompt});

    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': modelName,
              'messages': messages,
            }),
          )
          .timeout(timeout);

      stopwatch.stop();

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text =
            data['choices']?[0]?['message']?['content'] as String? ?? '';
        final usage = data['usage'] as Map<String, dynamic>?;

        return AIResponse(
          text: text,
          providerName: name,
          modelUsed: modelName,
          promptTokens: usage?['prompt_tokens'] as int?,
          completionTokens: usage?['completion_tokens'] as int?,
          totalTokens: usage?['total_tokens'] as int?,
          executionTime: stopwatch.elapsed,
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AIProviderException(
          message: 'API Key DeepSeek tidak sah.',
          kind: AIErrorKind.authentication,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else if (response.statusCode == 429 || response.statusCode >= 500) {
        throw AIProviderException(
          message: 'DeepSeek Server sibuk / Rate Limit.',
          kind: AIErrorKind.recoverable,
          providerName: name,
          statusCode: response.statusCode,
        );
      } else {
        throw AIProviderException(
          message: 'Request DeepSeek gagal (${response.statusCode}): ${response.body}',
          kind: AIErrorKind.invalidRequest,
          providerName: name,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw AIProviderException(
        message: 'DeepSeek API connection timeout.',
        kind: AIErrorKind.recoverable,
        providerName: name,
      );
    } catch (e) {
      if (e is AIProviderException) rethrow;
      throw AIProviderException(
        message: 'Jaringan ke DeepSeek error: $e',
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
