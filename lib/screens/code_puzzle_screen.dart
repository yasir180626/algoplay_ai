
import 'package:flutter/material.dart';

class CodePuzzleScreen extends StatefulWidget {
  final ValueChanged<int>? onCompleted;

  const CodePuzzleScreen({
    super.key,
    this.onCompleted,
  });

  @override
  State<CodePuzzleScreen> createState() => _CodePuzzleScreenState();
}

class _CodePuzzleScreenState extends State<CodePuzzleScreen> {
  static const int rewardXp = 20;

  final List<String> initialLines = [
    'print("Halo, \$nama!");',
    '}',
    'String nama = "Yasir";',
    'void main() {',
  ];

  final List<String> correctLines = [
    'void main() {',
    'String nama = "Yasir";',
    'print("Halo, \$nama!");',
    '}',
  ];

  late List<String> lines;

  bool checked = false;
  bool completed = false;
  bool showHint = false;
  bool isCorrect = false;
  int attempts = 0;

  @override
  void initState() {
    super.initState();
    lines = List.from(initialLines);
  }

  void reorderLines(int oldIndex, int newIndex) {
    if (completed) return;

    setState(() {
      if (newIndex > oldIndex) newIndex--;

      final item = lines.removeAt(oldIndex);
      lines.insert(newIndex, item);

      checked = false;
      isCorrect = false;
    });
  }

  void checkAnswer() {
    if (completed) return;

    final answerIsCorrect = List.generate(
      correctLines.length,
      (index) => lines[index] == correctLines[index],
    ).every((value) => value);

    setState(() {
      attempts++;
      checked = true;
      isCorrect = answerIsCorrect;

      if (answerIsCorrect) {
        completed = true;
      }
    });

    if (answerIsCorrect) {
      widget.onCompleted?.call(rewardXp);
    }
  }

  void resetPuzzle() {
    setState(() {
      lines = List.from(initialLines);
      checked = false;
      completed = false;
      showHint = false;
      isCorrect = false;
      attempts = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101B42),
      appBar: AppBar(
        title: const Text(
          'Code Puzzle',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF17285A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF101B42),
              Color(0xFF173C75),
              Color(0xFF116B91),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Informasi misi
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'MISI 01 • PEMULA',
                          style: TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.3,
                          ),
                        ),
                        _infoChip(
                          Icons.star_rounded,
                          '+$rewardXp XP',
                          Colors.amber,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Sapaan Pertama!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Susun potongan kode berikut agar program '
                      'dapat menampilkan sapaan.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Tujuan permainan
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white24,
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HASIL YANG DIHARAPKAN',
                            style: TextStyle(
                              color: Colors.cyanAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Halo, Yasir!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Susun urutan kode',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Tekan dan tahan ikon geser untuk memindahkan kode.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Area drag and drop
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B1535),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.cyan.withOpacity(0.5),
                        ),
                      ),
                      child: ReorderableListView.builder(
                        shrinkWrap: true,
                        physics:
                            const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: lines.length,
                        onReorder: reorderLines,
                        itemBuilder: (context, index) {
                          return Container(
                            key: ValueKey(lines[index]),
                            margin: const EdgeInsets.symmetric(
                              vertical: 5,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1D3263),
                              borderRadius:
                                  BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white12,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  '${index + 1}.',
                                  style: const TextStyle(
                                    color: Colors.cyanAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    lines[index],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'monospace',
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Icon(
                                    Icons.drag_indicator,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 15),

                    // Petunjuk
                    if (showHint)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amber.withOpacity(0.5),
                          ),
                        ),
                        child: const Text(
                          'Petunjuk: Program Dart dimulai dengan '
                          'void main() { dan diakhiri dengan }. '
                          'Variabel harus dibuat sebelum digunakan.',
                          style: TextStyle(
                            color: Colors.amberAccent,
                            height: 1.5,
                          ),
                        ),
                      ),

                    // Hasil pemeriksaan
                    if (checked)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? Colors.green.withOpacity(0.18)
                              : Colors.red.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isCorrect
                              ? 'Hebat! Urutan kode kamu benar. '
                                  'Kamu mendapatkan $rewardXp XP.'
                              : 'Belum tepat. Coba periksa kembali '
                                  'urutan kode dan susun lagi.',
                          style: TextStyle(
                            color: isCorrect
                                ? Colors.greenAccent
                                : Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    const SizedBox(height: 22),

                    // Tombol periksa
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed:
                            completed ? null : checkAnswer,
                        icon: const Icon(Icons.check_circle),
                        label: const Text(
                          'Periksa Jawaban',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: const Color(0xFF102047),
                          disabledBackgroundColor:
                              Colors.green,
                          disabledForegroundColor: Colors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: completed
                                ? null
                                : () {
                                    setState(() {
                                      showHint = !showHint;
                                    });
                                  },
                            icon: const Icon(Icons.lightbulb),
                            label: const Text('Petunjuk'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.amber,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: resetPuzzle,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Ulangi'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    Text(
                      'Percobaan: $attempts',
                      style: const TextStyle(
                        color: Colors.white60,
                      ),
                    ),

                    if (completed) ...[
                      const SizedBox(height: 12),
                      const Center(
                        child: Text(
                          'MISI BERHASIL DISELESAIKAN!',
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoChip(
    IconData icon,
    String text,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
