import 'package:flutter/material.dart';
import '../../models/mission_model.dart';
import '../../services/progress_service.dart';
import '../../utils/fullscreen_helper.dart';

class ChallengeScreen extends StatefulWidget {
  final MissionModel mission;
  const ChallengeScreen({super.key, required this.mission});

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  final List<String> _availableBlocks = ['("Halo Dunia!");', 'print', 'main() {', '}'];
  final List<String> _userSequence = [];
  final List<String> _correctSequence = ['main() {', 'print', '("Halo Dunia!");', '}'];

  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    FullscreenHelper.enableFullscreen();
  }

  void _onBlockTap(String block) {
    setState(() {
      if (_userSequence.contains(block)) {
        _userSequence.remove(block);
      } else {
        _userSequence.add(block);
      }
    });
  }

  bool _checkAnswer() {
    if (_userSequence.length != _correctSequence.length) return false;
    for (int i = 0; i < _correctSequence.length; i++) {
      if (_userSequence[i] != _correctSequence[i]) return false;
    }
    return true;
  }

  /// Dialog Validasi Konfirmasi Keluar dari Misi
  Future<bool> _showExitConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0D1B2A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent),
            SizedBox(width: 8),
            Text('Keluar dari Misi?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari misi ini? Kemajuan penyusunan kode yang belum diselesaikan tidak akan disimpan.',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('YA, KELUAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldLeave = await _showExitConfirmation(context);
        if (shouldLeave && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF08111F),
        appBar: AppBar(
          title: Text(widget.mission.title, style: const TextStyle(fontSize: 16)),
          backgroundColor: const Color(0xFF0D1B2A),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
            tooltip: 'Keluar Misi',
            onPressed: () async {
              final shouldLeave = await _showExitConfirmation(context);
              if (shouldLeave && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Panel Informasi EMO AI
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14253A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.cyanAccent.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      Image.asset('assets/characters/emo_robot.png', height: 40, errorBuilder: (_, __, ___) => const Icon(Icons.smart_toy, color: Colors.cyanAccent)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.mission.learningSummary,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const Text('Susun Potongan Kode di Bawah Ini:', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),

                // Area Dropzone Kode
                Container(
                  constraints: BoxConstraints(maxHeight: 90),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF050C16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.cyanAccent, width: 1.5),
                  ),
                  child: _userSequence.isEmpty
                      ? const Center(child: Text('Ketuk opsi di bawah untuk menyusun kode...', style: TextStyle(color: Colors.white38, fontSize: 12)))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _userSequence.map((block) => Chip(
                            label: Text(block, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            backgroundColor: Colors.cyanAccent,
                            onDeleted: () => _onBlockTap(block),
                            deleteIconColor: Colors.black,
                          )).toList(),
                        ),
                ),
                const SizedBox(height: 16),

                const Text('Opsi Blok Kode:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),

                // Opsi Blok
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableBlocks.map((block) {
                    final isSelected = _userSequence.contains(block);
                    return FilterChip(
                      label: Text(block, style: TextStyle(color: isSelected ? Colors.white38 : Colors.white)),
                      selected: isSelected,
                      backgroundColor: const Color(0xFF1E3A5F),
                      selectedColor: Colors.grey.shade800,
                      onSelected: (_) => _onBlockTap(block),
                    );
                  }).toList(),
                ),

                const Spacer(),

                // Tombol Verifikasi
                ElevatedButton(
                  onPressed: _isFinished ? null : _validatePuzzle,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD54F),
                    foregroundColor: const Color(0xFF08111F),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('PERIKSA KODE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _validatePuzzle() async {
    if (_checkAnswer()) {
      setState(() => _isFinished = true);

      final isNew = await ProgressService.completeMission(
        missionId: widget.mission.id,
        xpReward: widget.mission.xpReward,
      );

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF0D1B2A),
          title: const Text('🎉 CODE PUZZLE SELESAI!', style: TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.bold)),
          content: Text(
            isNew ? 'Kode berhasil dijalankan! Kamu memperoleh +${widget.mission.xpReward} XP.' : 'Kode berhasil dijalankan!',
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent),
              child: const Text('LANJUTKAN', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Urutan kode masih belum tepat. Coba susun kembali!'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
}