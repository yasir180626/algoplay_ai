import 'dart:async';

import 'package:flutter/material.dart';

class ChallengeOutcome {
  const ChallengeOutcome({
    required this.level,
    required this.passed,
    required this.score,
  });

  final int level;
  final bool passed;
  final int score;
}

class ChallengeDialog extends StatefulWidget {
  const ChallengeDialog({
    required this.level,
    required this.checkpointCount,
    required this.checkpointTarget,
    super.key,
  });

  final int level;
  final int checkpointCount;
  final int checkpointTarget;

  @override
  State<ChallengeDialog> createState() => _ChallengeDialogState();
}

class _ChallengeQuestion {
  const _ChallengeQuestion({
    required this.prompt,
    required this.options,
    required this.answerIndex,
  });

  final String prompt;
  final List<String> options;
  final int answerIndex;
}

class _ChallengeDialogState extends State<ChallengeDialog> {
  static const List<_ChallengeQuestion> _levelOneQuestions = [
    _ChallengeQuestion(
      prompt: 'Pilih urutan langkah algoritma yang benar.',
      options: [
        'Input → Process → Output',
        'Output → Input → Process',
        'Process → Output → Input',
      ],
      answerIndex: 0,
    ),
  ];

  static const List<_ChallengeQuestion> _levelTwoQuestions = [
    _ChallengeQuestion(
      prompt:
          'Loop harus berjalan 5 kali, mulai dari i = 0. Kondisi mana yang tepat?',
      options: ['i <= 5', 'i < 5', 'i > 5'],
      answerIndex: 1,
    ),
  ];

  static const List<_ChallengeQuestion> _levelThreeQuestions = [
    _ChallengeQuestion(
      prompt: 'x = 2; print(x + 3). Apa output-nya?',
      options: ['4', '5', '6'],
      answerIndex: 1,
    ),
    _ChallengeQuestion(
      prompt: 'Loop mencetak i dari 1 sampai 3. Apa urutan output-nya?',
      options: ['0, 1, 2', '1, 2, 3', '1, 2'],
      answerIndex: 1,
    ),
    _ChallengeQuestion(
      prompt: 'Jika score = 75 dan kondisi score >= 80 memilih A, output-nya?',
      options: ['A', 'B', '80'],
      answerIndex: 1,
    ),
    _ChallengeQuestion(
      prompt: 'total = 1; total = total * 3; print(total). Apa output-nya?',
      options: ['1', '3', '4'],
      answerIndex: 1,
    ),
    _ChallengeQuestion(
      prompt: 'Switch memilih case 2 dengan output B. Apa hasilnya?',
      options: ['A', 'B', 'C'],
      answerIndex: 1,
    ),
  ];

  int _questionIndex = 0;
  int _correctAnswers = 0;
  int? _selectedOption;
  int _secondsRemaining = 60;
  Timer? _timer;

  List<_ChallengeQuestion> get _questions => switch (widget.level) {
        1 => _levelOneQuestions,
        2 => _levelTwoQuestions,
        3 => _levelThreeQuestions,
        _ => const [],
      };

  @override
  void initState() {
    super.initState();
    if (widget.level == 2) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (_secondsRemaining <= 1) {
          timer.cancel();
          _finish(false, 0);
          return;
        }
        setState(() => _secondsRemaining--);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _submitAnswer() {
    final question = _questions[_questionIndex];
    final correctAnswers =
        _correctAnswers + (_selectedOption == question.answerIndex ? 1 : 0);

    if (_questionIndex + 1 < _questions.length) {
      setState(() {
        _correctAnswers = correctAnswers;
        _questionIndex++;
        _selectedOption = null;
      });
      return;
    }

    final score = (correctAnswers * 100 / _questions.length).floor();
    _finish(score >= 80, score);
  }

  void _finish(bool passed, int score) {
    _timer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pop(
      ChallengeOutcome(
        level: widget.level,
        passed: passed,
        score: score,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    final question = questions[_questionIndex];
    final title = switch (widget.level) {
      1 => 'Sequential / Quiz',
      2 => 'Bug Hunter',
      3 => 'Predict Output',
      _ => 'Tantangan',
    };

    return AlertDialog(
      backgroundColor: const Color(0xFF101D35),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          if (widget.level == 2)
            Text(
              '${_secondsRemaining}s',
              style: const TextStyle(
                color: Color(0xFFFFD54F),
                fontSize: 16,
              ),
            ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Checkpoint ${widget.checkpointCount}/${widget.checkpointTarget}'
              '${widget.level == 3 ? ' · Soal ${_questionIndex + 1}/${questions.length}' : ''}',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Text(
              question.prompt,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (var index = 0; index < question.options.length; index++)
              Card(
                color: _selectedOption == index
                    ? const Color(0xFF16466B)
                    : const Color(0xFF17263F),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    _selectedOption == index
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: Colors.cyanAccent,
                  ),
                  title: Text(
                    question.options[index],
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => setState(() => _selectedOption = index),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _finish(false, 0),
          child: const Text('Menyerah'),
        ),
        ElevatedButton(
          onPressed: _selectedOption == null ? null : _submitAnswer,
          child: Text(
            _questionIndex + 1 == questions.length ? 'KIRIM' : 'LANJUT',
          ),
        ),
      ],
    );
  }
}
