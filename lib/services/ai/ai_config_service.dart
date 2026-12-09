import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layanan konfigurasi AI terpadu untuk AlgoPlay.
/// Kunci API disediakan langsung oleh aplikasi dari bundle konfigurasi,
/// sehingga pengguna/pemain tidak perlu dan tidak diminta memasukkan API key sama sekali.
class AIConfigService {
  static const String _keyProviderOrder = 'ai_provider_order';

  // SharedPreferences keys
  static const String _keyGeminiKey = 'gemini_api_key';
  static const String _keyOpenAIKey = 'openai_api_key';
  static const String _keyDeepSeekKey = 'deepseek_api_key';
  static const String _keyOpenRouterKey = 'openrouter_api_key';

  static const String _keyGeminiModel = 'gemini_model';
  static const String _keyOpenAIModel = 'openai_model';
  static const String _keyDeepSeekModel = 'deepseek_model';
  static const String _keyOpenRouterModel = 'openrouter_model';

  // Default models yang terbukti stabil & efisien untuk edukasi
  static const String defaultGeminiModel = 'gemini-1.5-flash';
  static const String defaultOpenAIModel = 'gpt-4o-mini';
  static const String defaultDeepSeekModel = 'deepseek-chat';
  static const String defaultOpenRouterModel = 'liquid/lfm-3b';

  // Kunci API tidak disimpan di source code.
  static const String _defaultGeminiKey = '';
  static const String _defaultOpenAIKey = '';
  static const String _defaultDeepSeekKey = '';
  static const String _defaultOpenRouterKey = '';

  static Map<String, dynamic>? _cachedBundleJson;

  /// Membaca konfigurasi bundle secara otomatis (dari asset bundle atau file lokal)
  static Future<Map<String, dynamic>> _loadBundleConfig() async {
    if (_cachedBundleJson != null) return _cachedBundleJson!;

    // 1. Coba dari asset bundle (dalam APK Android / iOS)
    for (final path in ['assets/gemini.env.json', 'gemini.env.json']) {
      try {
        final content = await rootBundle.loadString(path);
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          _cachedBundleJson = decoded;
          return _cachedBundleJson!;
        }
      } catch (_) {}
    }

    // 2. Coba dari file lokal (desktop / emulator host)
    if (!kIsWeb) {
      for (final path in ['gemini.env.json', 'assets/gemini.env.json']) {
        try {
          final file = File(path);
          if (await file.exists()) {
            final content = await file.readAsString();
            final decoded = jsonDecode(content);
            if (decoded is Map<String, dynamic>) {
              _cachedBundleJson = decoded;
              return _cachedBundleJson!;
            }
          }
        } catch (_) {}
      }
    }

    _cachedBundleJson = {};
    return _cachedBundleJson!;
  }

  static Future<List<String>> getProviderOrder() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyProviderOrder) ??
        ['gemini', 'openai', 'deepseek', 'openrouter'];
  }

  static Future<void> saveProviderOrder(List<String> order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyProviderOrder, order);
  }

  /// Mengambil API Key secara transparan tanpa intervensi pengguna:
  /// Prioritas: SharedPreferences -> Asset/Env Bundle -> Developer Default Key
  static Future<String> getApiKey(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    final bundle = await _loadBundleConfig();

    String key = '';
    switch (providerId) {
      case 'gemini':
        key = prefs.getString(_keyGeminiKey) ??
            (bundle['GEMINI_API_KEY'] as String?) ??
            _defaultGeminiKey;
        break;
      case 'openai':
        key = prefs.getString(_keyOpenAIKey) ??
            (bundle['OPENAI_API_KEY'] as String?) ??
            _defaultOpenAIKey;
        break;
      case 'deepseek':
        key = prefs.getString(_keyDeepSeekKey) ??
            (bundle['DEEPSEEK_API_KEY'] as String?) ??
            _defaultDeepSeekKey;
        break;
      case 'openrouter':
        key = prefs.getString(_keyOpenRouterKey) ??
            (bundle['OPENROUTER_API_KEY'] as String?) ??
            _defaultOpenRouterKey;
        break;
    }

    return key.trim();
  }

  static Future<void> saveApiKey(String providerId, String key) async {
    final prefs = await SharedPreferences.getInstance();
    final clean = key.trim();
    switch (providerId) {
      case 'gemini':
        await prefs.setString(_keyGeminiKey, clean);
        break;
      case 'openai':
        await prefs.setString(_keyOpenAIKey, clean);
        break;
      case 'deepseek':
        await prefs.setString(_keyDeepSeekKey, clean);
        break;
      case 'openrouter':
        await prefs.setString(_keyOpenRouterKey, clean);
        break;
    }
  }

  static Future<String> getModel(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    final bundle = await _loadBundleConfig();

    switch (providerId) {
      case 'gemini':
        return prefs.getString(_keyGeminiModel) ??
            (bundle['GEMINI_MODEL'] as String?) ??
            defaultGeminiModel;
      case 'openai':
        return prefs.getString(_keyOpenAIModel) ??
            (bundle['OPENAI_MODEL'] as String?) ??
            defaultOpenAIModel;
      case 'deepseek':
        return prefs.getString(_keyDeepSeekModel) ??
            (bundle['DEEPSEEK_MODEL'] as String?) ??
            defaultDeepSeekModel;
      case 'openrouter':
        return prefs.getString(_keyOpenRouterModel) ??
            (bundle['OPENROUTER_MODEL'] as String?) ??
            defaultOpenRouterModel;
      default:
        return '';
    }
  }

  static Future<void> saveModel(String providerId, String model) async {
    final prefs = await SharedPreferences.getInstance();
    switch (providerId) {
      case 'gemini':
        await prefs.setString(_keyGeminiModel, model);
        break;
      case 'openai':
        await prefs.setString(_keyOpenAIModel, model);
        break;
      case 'deepseek':
        await prefs.setString(_keyDeepSeekModel, model);
        break;
      case 'openrouter':
        await prefs.setString(_keyOpenRouterModel, model);
        break;
    }
  }

  static Future<bool> isEnabled(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('${providerId}_enabled') ?? true;
  }

  static Future<void> setEnabled(String providerId, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${providerId}_enabled', enabled);
  }
}
