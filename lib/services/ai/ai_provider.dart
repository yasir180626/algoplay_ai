import 'dart:async';

/// Model standar respons AI untuk konsistensi UI EMO AI
class AIResponse {
  final String text;
  final String providerName;
  final String modelUsed;
  final int? promptTokens;
  final int? completionTokens;
  final int? totalTokens;
  final Duration executionTime;

  AIResponse({
    required this.text,
    required this.providerName,
    required this.modelUsed,
    this.promptTokens,
    this.completionTokens,
    this.totalTokens,
    required this.executionTime,
  });
}

/// Jenis Error untuk membedakan apakah perlu Fallback
enum AIErrorKind {
  recoverable,    // Timeout, Rate Limit, 5xx Server Error -> fallback ke provider berikutnya
  authentication, // 401, 403 Invalid API Key -> STOP, jangan fallback
  invalidRequest, // 400 Bad Request -> bisa fallback tergantung konteks
  disabled,       // Provider Off / Key Empty -> lanjut ke berikutnya
  unknown,
}

class AIProviderException implements Exception {
  final String message;
  final AIErrorKind kind;
  final String providerName;
  final int? statusCode;

  AIProviderException({
    required this.message,
    required this.kind,
    required this.providerName,
    this.statusCode,
  });

  @override
  String toString() => '[$providerName${statusCode != null ? " HTTP $statusCode" : ""}]: $message ($kind)';
}

/// Contract Interface untuk setiap Provider AI
abstract class AIProvider {
  String get id;
  String get name;
  bool get isEnabled;
  String get apiKey;
  String get selectedModel;

  Future<AIResponse> generateResponse({
    required String prompt,
    List<Map<String, String>>? chatHistory,
    Duration timeout = const Duration(seconds: 20),
  });

  Future<bool> testConnection();
}
