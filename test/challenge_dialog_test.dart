import 'package:algoplay_ai/screens/challenge_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Predict Output passes at exactly 80 percent', (tester) async {
    ChallengeOutcome? outcome;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                outcome = await showDialog<ChallengeOutcome>(
                  context: context,
                  builder: (_) => const ChallengeDialog(
                    level: 3,
                    checkpointCount: 3,
                    checkpointTarget: 3,
                  ),
                );
              },
              child: const Text('Start challenge'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Start challenge'));
    await tester.pumpAndSettle();

    const answers = <String>['5', '1, 2, 3', 'B', '3', 'A'];
    for (var index = 0; index < answers.length; index++) {
      await tester.tap(find.text(answers[index]));
      await tester.pump();
      await tester
          .tap(find.text(index == answers.length - 1 ? 'KIRIM' : 'LANJUT'));
      await tester.pumpAndSettle();
    }

    expect(outcome?.passed, isTrue);
    expect(outcome?.score, 80);
  });
}
