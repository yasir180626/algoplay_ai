import 'package:flutter/material.dart';
import '../../services/ai/ai_config_service.dart';
import '../../services/ai/providers/gemini_provider.dart';
import '../../services/ai/providers/openai_provider.dart';
import '../../services/ai/providers/deepseek_provider.dart';
import '../../services/ai/providers/openrouter_provider.dart';

class AISettingsScreen extends StatefulWidget {
  const AISettingsScreen({super.key});

  @override
  State<AISettingsScreen> createState() => _AISettingsScreenState();
}

class _AISettingsScreenState extends State<AISettingsScreen> {
  List<String> _providerOrder = ['gemini', 'openai', 'deepseek', 'openrouter'];
  final Map<String, TextEditingController> _keyControllers = {};
  final Map<String, TextEditingController> _modelControllers = {};
  final Map<String, bool> _enabledMap = {};
  final Map<String, String> _statusMap = {};
  final Map<String, bool> _testingMap = {};

  final Map<String, String> _providerNames = {
    'gemini': 'Google Gemini',
    'openai': 'OpenAI GPT',
    'deepseek': 'DeepSeek AI',
    'openrouter': 'OpenRouter Aggregator',
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final order = await AIConfigService.getProviderOrder();
    setState(() => _providerOrder = order);

    for (final id in _providerNames.keys) {
      final key = await AIConfigService.getApiKey(id);
      final model = await AIConfigService.getModel(id);
      final enabled = await AIConfigService.isEnabled(id);

      _keyControllers[id] = TextEditingController(text: key);
      _modelControllers[id] = TextEditingController(text: model);
      _enabledMap[id] = enabled;
      _statusMap[id] = 'Belum diuji';
      _testingMap[id] = false;
    }
    setState(() {});
  }

  Future<void> _testProvider(String id) async {
    setState(() {
      _testingMap[id] = true;
      _statusMap[id] = 'Menguji koneksi...';
    });

    final inputKey = _keyControllers[id]?.text.trim() ?? '';
    final key = inputKey.isNotEmpty ? inputKey : await AIConfigService.getApiKey(id);
    final inputModel = _modelControllers[id]?.text.trim() ?? '';
    final model = inputModel.isNotEmpty ? inputModel : await AIConfigService.getModel(id);
    bool success = false;

    if (id == 'gemini') {
      success = await GeminiProvider(apiKey: key, selectedModel: model).testConnection();
    } else if (id == 'openai') {
      success = await OpenAIProvider(apiKey: key, selectedModel: model).testConnection();
    } else if (id == 'deepseek') {
      success = await DeepSeekProvider(apiKey: key, selectedModel: model).testConnection();
    } else if (id == 'openrouter') {
      success = await OpenRouterProvider(apiKey: key, selectedModel: model).testConnection();
    }

    setState(() {
      _testingMap[id] = false;
      _statusMap[id] = success ? '✅ Terhubung (Online)' : '❌ Gagal Terhubung';
    });
  }

  Future<void> _saveSettings() async {
    await AIConfigService.saveProviderOrder(_providerOrder);
    for (final id in _providerNames.keys) {
      await AIConfigService.saveApiKey(id, _keyControllers[id]?.text.trim() ?? '');
      await AIConfigService.saveModel(id, _modelControllers[id]?.text.trim() ?? '');
      await AIConfigService.setEnabled(id, _enabledMap[id] ?? true);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfigurasi Multi-Provider AI Berhasil Disimpan!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08111F),
      appBar: AppBar(
        title: const Text('Konfigurasi EMO AI / AI Tutor'),
        backgroundColor: const Color(0xFF0D1B2A),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_rounded, color: Colors.cyanAccent),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: ReorderableListView(
        padding: const EdgeInsets.all(16),
        onReorder: (oldIndex, newIndex) {
          setState(() {
            if (newIndex > oldIndex) newIndex -= 1;
            final item = _providerOrder.removeAt(oldIndex);
            _providerOrder.insert(newIndex, item);
          });
        },
        children: [
          for (int index = 0; index < _providerOrder.length; index++)
            _buildProviderCard(_providerOrder[index], index),
        ],
      ),
    );
  }

  Widget _buildProviderCard(String id, int index) {
    final name = _providerNames[id] ?? id;
    final isEnabled = _enabledMap[id] ?? true;
    final isTesting = _testingMap[id] ?? false;
    final status = _statusMap[id] ?? '';

    return Card(
      key: ValueKey(id),
      color: const Color(0xFF14253A),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isEnabled ? (index == 0 ? Colors.cyanAccent : Colors.white24) : Colors.redAccent.withOpacity(0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  index == 0 ? Icons.star_rounded : Icons.drag_handle_rounded,
                  color: index == 0 ? Colors.yellowAccent : Colors.white54,
                ),
                const SizedBox(width: 8),
                Text(
                  '$name ${index == 0 ? '(Utama)' : '(Fallback ${index})'}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const Spacer(),
                Switch(
                  value: isEnabled,
                  activeColor: Colors.cyanAccent,
                  onChanged: (val) {
                    setState(() => _enabledMap[id] = val);
                  },
                ),
              ],
            ),
            if (isEnabled) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _keyControllers[id],
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'API Key',
                  labelStyle: const TextStyle(color: Colors.white60),
                  filled: true,
                  fillColor: const Color(0xFF08111F),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _modelControllers[id],
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'Nama Model (e.g. gemini-1.5-flash / gpt-4o-mini)',
                  labelStyle: const TextStyle(color: Colors.white60),
                  filled: true,
                  fillColor: const Color(0xFF08111F),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(status, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ElevatedButton(
                    onPressed: isTesting ? null : () => _testProvider(id),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00D9FF)),
                    child: isTesting
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Uji Koneksi', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}