import 'package:algoplay_ai/services/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('challenge results enforce the pass score for each challenge', () {
    expect(
      FirebaseService.isValidChallengeResult(
        level: 1,
        passed: true,
        score: 100,
      ),
      isTrue,
    );
    expect(
      FirebaseService.isValidChallengeResult(
        level: 2,
        passed: true,
        score: 99,
      ),
      isFalse,
    );
    expect(
      FirebaseService.isValidChallengeResult(
        level: 3,
        passed: true,
        score: 80,
      ),
      isTrue,
    );
    expect(
      FirebaseService.isValidChallengeResult(
        level: 3,
        passed: true,
        score: 79,
      ),
      isFalse,
    );
    expect(
      FirebaseService.isValidChallengeResult(
        level: 1,
        passed: false,
        score: 100,
      ),
      isFalse,
    );
    expect(
      FirebaseService.isValidChallengeResult(
        level: 4,
        passed: true,
        score: 100,
      ),
      isFalse,
    );
  });
}
