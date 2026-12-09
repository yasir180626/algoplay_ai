import 'dart:developer' as developer;
import 'ai_provider.dart';
import 'ai_config_service.dart';
import 'providers/gemini_provider.dart';
import 'providers/openai_provider.dart';
import 'providers/deepseek_provider.dart';
import 'providers/openrouter_provider.dart';

class AIProviderManager {
  static final AIProviderManager _instance = AIProviderManager._internal();
  factory AIProviderManager() => _instance;
  AIProviderManager._internal();

  /// Nama provider yang terakhir berhasil merespons
  String? lastActiveProviderName;

  /// Membangun rantai provider sesuai urutan fallback yang aktif
  Future<List<AIProvider>> _buildProvidersChain() async {
    final order = await AIConfigService.getProviderOrder();
    final List<AIProvider> chain = [];

    for (final id in order) {
      final isEnabled = await AIConfigService.isEnabled(id);
      if (!isEnabled) continue;

      final apiKey = await AIConfigService.getApiKey(id);
      if (apiKey.isEmpty) continue;

      final model = await AIConfigService.getModel(id);

      switch (id) {
        case 'gemini':
          chain.add(GeminiProvider(apiKey: apiKey, selectedModel: model));
          break;
        case 'openai':
          chain.add(OpenAIProvider(apiKey: apiKey, selectedModel: model));
          break;
        case 'deepseek':
          chain.add(DeepSeekProvider(apiKey: apiKey, selectedModel: model));
          break;
        case 'openrouter':
          chain.add(OpenRouterProvider(apiKey: apiKey, selectedModel: model));
          break;
      }
    }
    return chain;
  }

  /// Eksekusi utama dengan Automatic Sequential Fallback.
  /// Mencoba provider utama (Gemini). Jika gagal, otomatis beralih ke
  /// OpenAI -> DeepSeek -> OpenRouter secara transparan di balik layar.
  Future<AIResponse> generateResponse({
    required String prompt,
    List<Map<String, String>>? chatHistory,
  }) async {
    final providers = await _buildProvidersChain();

    if (providers.isEmpty) {
      throw Exception(
        'EMO AI sedang dalam pemeliharaan. Silakan coba sesaat lagi ya!',
      );
    }

    final List<String> errorLogs = [];

    for (int i = 0; i < providers.length; i++) {
      final provider = providers[i];
      developer.log(
        '[Fallback Chain ${i + 1}/${providers.length}] Menghubungi: ${provider.name} (${provider.selectedModel})',
        name: 'AlgoPlay.AIManager',
      );

      try {
        final response = await provider.generateResponse(
          prompt: prompt,
          chatHistory: chatHistory,
          timeout: const Duration(seconds: 15),
        );

        lastActiveProviderName = response.providerName;
        developer.log(
          'SUCCESS via ${response.providerName} | model=${response.modelUsed} | ${response.executionTime.inMilliseconds}ms',
          name: 'AlgoPlay.AIManager',
        );
        return response;
      } on AIProviderException catch (e) {
        errorLogs.add('${provider.name}: ${e.message}');
        developer.log(
          'FAILED [${e.kind.name}] pada ${provider.name}: ${e.message}',
          name: 'AlgoPlay.AIManager',
        );

        // Otomatis fallback ke provider berikutnya di urutan rantai
        if (i < providers.length - 1) {
          developer.log(
            'Beralih ke fallback provider berikutnya: ${providers[i + 1].name}...',
            name: 'AlgoPlay.AIManager',
          );
          continue;
        }
      } catch (e) {
        errorLogs.add('${provider.name}: $e');
        developer.log('Exception pada ${provider.name}: $e', name: 'AlgoPlay.AIManager');
        if (i < providers.length - 1) continue;
      }
    }

    // Jika seluruh provider dalam urutan fallback gagal
    developer.log('Seluruh AI Provider gagal: $errorLogs', name: 'AlgoPlay.AIManager');
    throw Exception(
      'Maaf, EMO sedang kesulitan terhubung ke server saat ini. Periksa koneksi internet Anda lalu coba lagi ya! 😊',
    );
  }
}
