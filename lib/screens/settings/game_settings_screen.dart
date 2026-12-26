import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/ai/ai_provider_manager.dart';
import '../../services/firebase_service.dart';
import '../../services/lobby_bgm_service.dart';
import '../../services/progress_service.dart';
import '../auth_gate.dart';

class GameSettingsScreen extends StatefulWidget {
  const GameSettingsScreen({super.key});

  @override
  State<GameSettingsScreen> createState() => _GameSettingsScreenState();
}

class _GameSettingsScreenState extends State<GameSettingsScreen> {
  static const _categories = [
    ('Umum', Icons.tune_rounded),
    ('Tampilan', Icons.desktop_windows_rounded),
    ('Suara', Icons.volume_up_rounded),
    ('AI Tutor', Icons.smart_toy_rounded),
    ('Akun', Icons.person_rounded),
  ];

  static const _background = Color(0xFF061323);
  static const _panel = Color(0xFF0B1D33);
  static const _cyan = Color(0xFF00D9FF);

  int _selectedCategory = 0;
  String _language = 'Bahasa Indonesia';
  String _graphics = 'Tinggi';
  String _controlMode = 'Sentuh';
  bool _autoSave = true;
  bool _soundEnabled = true;
  bool _musicEnabled = true;
  bool _aiTutorEnabled = true;
  double _volume = 0.75;
  double _brightness = 0.7;
  double _joystickScale = 1.0;
  double _controlOpacity = 0.85;
  String _selectedBgmTrack = LobbyBgmService.tracks.first.id;
  bool _isLoading = true;
  bool _isCheckingAi = false;
  String? _aiStatus;
  String _serverStatus = 'SERVER: BELUM DIUJI';
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      await LobbyBgmService.instance.init();
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _language = prefs.getString('game_settings_language') ?? _language;
        _graphics = prefs.getString('game_settings_graphics') ?? _graphics;
        _controlMode =
            prefs.getString('game_settings_control_mode') ?? _controlMode;
        _autoSave = prefs.getBool('game_settings_auto_save') ?? _autoSave;
        _soundEnabled = prefs.getBool('game_settings_sound') ?? _soundEnabled;
        _musicEnabled = prefs.getBool('game_settings_music') ?? _musicEnabled;
        _aiTutorEnabled =
            prefs.getBool('game_settings_ai_tutor') ?? _aiTutorEnabled;
        _volume = prefs.getDouble('game_settings_volume') ?? _volume;
        _brightness =
            prefs.getDouble('game_settings_brightness') ?? _brightness;
        _joystickScale =
            (prefs.getDouble('joystick_scale') ?? 1.0).clamp(0.7, 1.4);
        _controlOpacity =
            (prefs.getDouble('control_opacity') ?? 0.85).clamp(0.3, 1.0);
        _selectedBgmTrack = LobbyBgmService.instance.selectedTrackId;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat pengaturan permainan: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Pengaturan gagal dimuat. Nilai bawaan akan digunakan.');
    }
  }

  Future<void> _saveSettings() async {
    if (await _persistPreferences() && mounted) {
      _showMessage('Pengaturan berhasil disimpan.');
    }
  }

  Future<bool> _persistPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('game_settings_language', _language);
      await prefs.setString('game_settings_graphics', _graphics);
      await prefs.setString('game_settings_control_mode', _controlMode);
      await prefs.setBool('game_settings_auto_save', _autoSave);
      await prefs.setBool('game_settings_sound', _soundEnabled);
      await prefs.setBool('game_settings_music', _musicEnabled);
      await prefs.setBool('game_settings_ai_tutor', _aiTutorEnabled);
      await prefs.setDouble('game_settings_volume', _volume);
      await prefs.setDouble('game_settings_brightness', _brightness);
      await prefs.setDouble('joystick_scale', _joystickScale);
      await prefs.setDouble('control_opacity', _controlOpacity);
      await prefs.setString('lobby_bgm_track', _selectedBgmTrack);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Gagal menyimpan pengaturan permainan: $error\n$stackTrace');
      if (mounted) _showMessage('Gagal menyimpan pengaturan.');
      return false;
    }
  }

  void _updateSetting(VoidCallback update) {
    setState(update);
    if (_autoSave) unawaited(_persistPreferences());
  }

  Future<void> _checkAiConnection() async {
    setState(() {
      _isCheckingAi = true;
      _aiStatus = null;
      _serverStatus = 'SERVER: MENGUJI';
    });
    try {
      await AIProviderManager().generateResponse(
        prompt: 'Balas hanya dengan kata OK.',
      );
      if (mounted) {
        setState(() {
          _aiStatus = 'Koneksi AI berhasil.';
          _serverStatus = 'SERVER: ONLINE';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _aiStatus = 'Koneksi AI gagal: $error';
          _serverStatus = 'SERVER: OFFLINE';
        });
      }
    } finally {
      if (mounted) setState(() => _isCheckingAi = false);
    }
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text(
          'Reset progres?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'XP, level, dan misi yang sudah selesai akan dihapus. Pengaturan lain tidak berubah.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset progres'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ProgressService.resetProgress();
    if (mounted) _showMessage('Progres permainan sudah direset.');
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text(
          'Logout / Ganti Akun',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun ini?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orangeAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await LobbyBgmService.instance.stop();
    await FirebaseService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  Future<void> _confirmExitApp() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text(
          'Keluar Aplikasi',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await LobbyBgmService.instance.stop();
    await SystemNavigator.pop();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 430;
            final sidebarWidth = constraints.maxWidth < 620 ? 145.0 : 205.0;
            return Padding(
              padding: EdgeInsets.all(compact ? 10 : 18),
              child: Column(
                children: [
                  _buildHeader(compact, constraints.maxWidth < 560),
                  SizedBox(height: compact ? 10 : 16),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                            width: sidebarWidth, child: _buildSidebar(compact)),
                        const SizedBox(width: 14),
                        Expanded(child: _buildSettingsPane(compact)),
                      ],
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 12),
                  _buildActionBar(compact),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(bool compact, bool narrow) {
    final time =
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final serverLabel = _serverStatus.replaceFirst('SERVER: ', '');
    return Row(
      children: [
        _iconButton(Icons.arrow_back_rounded, 'Kembali',
            () => Navigator.maybePop(context)),
        SizedBox(width: compact ? 10 : 16),
        const Text(
          'SETTINGS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const Spacer(),
        Text(
          '$time  •  ${narrow ? serverLabel : _serverStatus}',
          style: TextStyle(
            color: Color(0xFF8DA8C4),
            fontSize: narrow ? 9 : 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(width: 8),
        _iconButton(
          Icons.help_outline_rounded,
          'Bantuan',
          () => _showMessage(
              'Pilih kategori lalu ubah pengaturan yang tersedia.'),
        ),
      ],
    );
  }

  Widget _buildSidebar(bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          for (var i = 0; i < _categories.length; i++) ...[
            _buildCategoryItem(i, compact),
            if (i < _categories.length - 1) SizedBox(height: compact ? 5 : 8),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryItem(int index, bool compact) {
    final selected = _selectedCategory == index;
    final item = _categories[index];
    return InkWell(
      onTap: () => setState(() => _selectedCategory = index),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 10 : 14,
        ),
        decoration: BoxDecoration(
          color: selected ? _cyan.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _cyan.withValues(alpha: 0.55) : Colors.white10,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                      color: _cyan.withValues(alpha: 0.12), blurRadius: 14)
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(item.$2, color: selected ? _cyan : Colors.white54, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontSize: compact ? 11 : 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.chevron_right_rounded, color: _cyan, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsPane(bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 20),
      decoration: _panelDecoration(),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _cyan))
          : SingleChildScrollView(
              child: _buildSelectedSettings(compact),
            ),
    );
  }

  Widget _buildSelectedSettings(bool compact) {
    switch (_selectedCategory) {
      case 0:
        return _buildGeneralSettings(compact);
      case 1:
        return _buildDisplaySettings(compact);
      case 2:
        return _buildSoundSettings(compact);
      case 3:
        return _buildAiSettings(compact);
      default:
        return _buildAccountSettings(compact);
    }
  }

  Widget _buildGeneralSettings(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('PREFERENSI UMUM', 'Sesuaikan pengalaman bermainmu'),
        _dividerLabel('BAHASA'),
        _languageDropdown(),
        _dividerLabel('KONTROL'),
        _switchRow(
          'Simpan otomatis',
          'Simpan pengaturan setelah perubahan',
          _autoSave,
          (value) {
            setState(() => _autoSave = value);
            unawaited(_persistPreferences());
          },
        ),
        SizedBox(height: compact ? 4 : 12),
        _diamondOptionGroup(
          title: 'Metode kontrol',
          options: const ['Sentuh', 'Keyboard'],
          value: _controlMode,
          onChanged: (value) => _updateSetting(() => _controlMode = value),
        ),
        _dividerLabel('ANALOG & TOMBOL KONTROL'),
        _sliderSetting(
          'Ukuran Analog',
          _joystickScale,
          (value) => _updateSetting(() => _joystickScale = value),
          compact,
          min: 0.7,
          max: 1.4,
        ),
        _sliderSetting(
          'Opacity Tombol & Analog',
          _controlOpacity,
          (value) => _updateSetting(() => _controlOpacity = value),
          compact,
          min: 0.3,
          max: 1.0,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 92,
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Center(
                  child: Opacity(
                    opacity: _controlOpacity,
                    child: Transform.scale(
                      scale: _joystickScale * 0.65,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.35),
                          border: Border.all(
                            color: _cyan.withValues(alpha: 0.6),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: _cyan,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => _updateSetting(() {
                _joystickScale = 1.0;
                _controlOpacity = 0.85;
              }),
              icon: const Icon(Icons.restore_rounded, size: 16),
              label: const Text('Reset Default'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Catatan: Diterapkan pada analog Flutter. Integrasi ke Canvas Unity dijadwalkan pada v2.0.',
          style: TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildDisplaySettings(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('TAMPILAN', 'Atur kualitas visual permainan'),
        _dividerLabel('KUALITAS GRAFIS'),
        _diamondOptionGroup(
          title: 'Preset grafis',
          options: const ['Rendah', 'Sedang', 'Tinggi'],
          value: _graphics,
          onChanged: (value) => _updateSetting(() => _graphics = value),
        ),
        _sliderSetting(
          'Kecerahan',
          _brightness,
          (value) => _updateSetting(() => _brightness = value),
          compact,
        ),
      ],
    );
  }

  Widget _buildSoundSettings(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('PENGATURAN SUARA', 'Atur audio permainan & backsound lobi'),
        _dividerLabel('SALURAN AUDIO'),
        _switchRow(
          'Efek suara',
          'Suara tombol dan karakter',
          _soundEnabled,
          (value) => _updateSetting(() => _soundEnabled = value),
        ),
        _switchRow(
          'Musik latar (Lobi)',
          'Putar backsound lobi secara berulang',
          _musicEnabled,
          (value) {
            _updateSetting(() => _musicEnabled = value);
            unawaited(LobbyBgmService.instance.setMusicEnabled(value));
          },
        ),
        _sliderSetting(
          'Volume utama',
          _volume,
          (value) {
            _updateSetting(() => _volume = value);
            unawaited(LobbyBgmService.instance.setVolume(value));
          },
          compact,
        ),
        _dividerLabel('PILIH BACKSOUND LOBI'),
        DropdownButtonFormField<String>(
          key: ValueKey(_selectedBgmTrack),
          initialValue: _selectedBgmTrack,
          dropdownColor: _panel,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: _background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
          ),
          items: LobbyBgmService.tracks
              .map(
                (track) => DropdownMenuItem<String>(
                  value: track.id,
                  child: Text(track.title),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            _updateSetting(() => _selectedBgmTrack = value);
            unawaited(LobbyBgmService.instance.setTrack(value));
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'File .mp3 BGM dapat ditempatkan di assets/audio/bgm/ dan didaftarkan di pubspec.yaml.',
          style: TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildAiSettings(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('AI TUTOR', 'Kelola asisten belajar AI'),
        _dividerLabel('ASISTEN PEMBELAJARAN'),
        _switchRow(
          'EMO AI Tutor',
          'Aktifkan bantuan belajar berbasis AI',
          _aiTutorEnabled,
          (value) => _updateSetting(() => _aiTutorEnabled = value),
        ),
        if (_aiStatus != null) ...[
          const SizedBox(height: 8),
          Text(
            _aiStatus!,
            style: TextStyle(
              color: _aiStatus!.startsWith('Koneksi AI berhasil')
                  ? Colors.greenAccent
                  : Colors.orangeAccent,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAccountSettings(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('AKUN', 'Pengaturan akun dan data permainan'),
        _dividerLabel('AKSES AKUN & APLIKASI'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Logout / Ganti Akun'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orangeAccent,
                side: const BorderSide(color: Colors.orangeAccent),
              ),
            ),
            FilledButton.icon(
              onPressed: _confirmExitApp,
              icon: const Icon(Icons.power_settings_new_rounded, size: 18),
              label: const Text('Keluar Aplikasi'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
            ),
          ],
        ),
        _dividerLabel('DATA LOKAL'),
        const Text(
          'Preferensi disimpan secara lokal di perangkat. Reset progres hanya menghapus XP, level, dan misi selesai.',
          style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _cyan,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 3),
        Text(subtitle,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }

  Widget _dividerLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Colors.white12)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
          const Expanded(child: Divider(color: Colors.white12)),
        ],
      ),
    );
  }

  Widget _diamondOptionGroup({
    required String title,
    required List<String> options,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              InkWell(
                onTap: () => onChanged(option),
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.rotate(
                      angle: 0.785398,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: value == option ? _cyan : Colors.white38,
                            width: 1.5,
                          ),
                          color: value == option
                              ? _cyan.withValues(alpha: 0.25)
                              : Colors.transparent,
                        ),
                        child: value == option
                            ? const Icon(Icons.check, size: 10, color: _cyan)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      option,
                      style: TextStyle(
                        color: value == option ? Colors.white : Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _switchRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
                Text(subtitle,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 10)),
              ],
            ),
          ),
          _pillSwitch(value, onChanged),
        ],
      ),
    );
  }

  Widget _pillSwitch(bool value, ValueChanged<bool> onChanged) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 72,
        height: 29,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? _cyan.withValues(alpha: 0.22) : Colors.white10,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: value ? _cyan : Colors.white24),
        ),
        child: Stack(
          children: [
            Align(
              alignment: value ? Alignment.centerLeft : Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(
                  value ? 'On' : 'Off',
                  style: TextStyle(
                    color: value ? _cyan : Colors.white60,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            Align(
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? _cyan : Colors.white54,
                  boxShadow: value
                      ? [
                          BoxShadow(
                              color: _cyan.withValues(alpha: 0.45),
                              blurRadius: 8)
                        ]
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sliderSetting(
    String title,
    double value,
    ValueChanged<double> onChanged,
    bool compact, {
    double min = 0.0,
    double max = 1.0,
  }) {
    final clamped = value.clamp(min, max);
    return Padding(
      padding: EdgeInsets.only(top: compact ? 10 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(title,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12))),
              Text('${(clamped * 100).round()}%',
                  style: const TextStyle(color: _cyan, fontSize: 11)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _cyan,
              inactiveTrackColor: Colors.white12,
              thumbColor: Colors.white,
              overlayColor: _cyan.withValues(alpha: 0.15),
              trackHeight: 3,
            ),
            child: Slider(
              value: clamped,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _languageDropdown() {
    return DropdownButtonFormField<String>(
      key: ValueKey(_language),
      initialValue: _language,
      dropdownColor: _panel,
      style: const TextStyle(color: Colors.white, fontSize: 12),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: _background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
      ),
      items: const [
        DropdownMenuItem(
            value: 'Bahasa Indonesia', child: Text('Bahasa Indonesia')),
        DropdownMenuItem(value: 'English', child: Text('English')),
      ],
      onChanged: (value) {
        if (value != null) _updateSetting(() => _language = value);
      },
    );
  }

  Widget _buildActionBar(bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 8),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          SizedBox(width: compact ? 145 : 190, child: _languageDropdown()),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _isCheckingAi ? null : _checkAiConnection,
                    icon: _isCheckingAi
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering_rounded, size: 16),
                    label: const Text('Cek Koneksi AI'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _saveSettings,
                    icon: const Icon(Icons.save_rounded, size: 16),
                    label: const Text('Simpan Pengaturan'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _confirmResetProgress,
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text('Reset Progres'),
                    style:
                        TextButton.styleFrom(foregroundColor: Colors.redAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: _cyan),
        style: IconButton.styleFrom(
          backgroundColor: _panel,
          side: BorderSide(color: _cyan.withValues(alpha: 0.35)),
        ),
      ),
    );
  }

  BoxDecoration _panelDecoration() => BoxDecoration(
        color: _panel.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cyan.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(color: _cyan.withValues(alpha: 0.05), blurRadius: 16),
        ],
      );
}
