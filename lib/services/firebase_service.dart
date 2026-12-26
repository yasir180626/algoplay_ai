import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String usersCollection = 'users';

  static User? get currentUser => _auth.currentUser;
  static bool get isLoggedIn => _auth.currentUser != null;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();
  static String? get uid => _auth.currentUser?.uid;

  static Future<UserCredential> createAccount({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final UserCredential credential =
        await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final User? user = credential.user;
    if (user != null) {
      await user.updateDisplayName(displayName.trim());
      await user.reload();
      await ensureUserProfile(_auth.currentUser ?? user);
    }
    return credential;
  }

  static Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final User? user = credential.user;
    if (user != null) {
      await ensureUserProfile(user, recordLogin: true);
    }
    return credential;
  }

  static Future<UserCredential?> signInWithGoogle() async {
    final GoogleAuthProvider googleProvider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');

    final UserCredential userCredential;

    if (kIsWeb) {
      userCredential = await _auth.signInWithPopup(googleProvider);
    } else {
      final GoogleSignIn googleSignIn =
          GoogleSignIn(scopes: <String>['email', 'profile']);
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      userCredential = await _auth.signInWithCredential(credential);
    }

    final User? user = userCredential.user;
    if (user != null) {
      await ensureUserProfile(user, recordLogin: true);
    }
    return userCredential;
  }

  static Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  static DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection(usersCollection).doc(uid);

  static Future<void> ensureUserProfile(
    User user, {
    bool recordLogin = false,
  }) async {
    final DocumentReference<Map<String, dynamic>> docRef = _userDoc(user.uid);
    await _db.runTransaction<void>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(docRef);
      final Map<String, dynamic> existing =
          snapshot.data() ?? <String, dynamic>{};
      final String displayName = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (existing['displayName'] as String?) ??
              (existing['username'] as String?) ??
              user.email?.split('@').first ??
              'Player';

      final Map<String, dynamic> profile = <String, dynamic>{
        'email': user.email ?? existing['email'] ?? '',
        'displayName': displayName,
        'selectedCharacter':
            (existing['selectedCharacter'] as String? ?? 'timo')
                .trim()
                .toLowerCase(),
        'xp': existing['xp'] ?? 0,
        'level': existing['level'] ?? 1,
        'coins': existing['coins'] ?? 0,
        'streak': existing['streak'] ?? 1,
        'badges': existing['badges'] ?? <String>[],
        'unlockedLevel': existing['unlockedLevel'] ?? 1,
        'completedLevels': existing['completedLevels'] ?? <int>[],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (!snapshot.exists) {
        profile['createdAt'] = FieldValue.serverTimestamp();
        profile['lastLogin'] = FieldValue.serverTimestamp();
      } else if (recordLogin) {
        final Timestamp? lastLogin = existing['lastLogin'] is Timestamp
            ? existing['lastLogin'] as Timestamp
            : null;
        final DateTime today = DateTime.now();
        int streak = (existing['streak'] as num?)?.toInt() ?? 1;
        if (lastLogin != null) {
          final DateTime last = lastLogin.toDate();
          final DateTime todayDate =
              DateTime(today.year, today.month, today.day);
          final DateTime lastDate = DateTime(last.year, last.month, last.day);
          final int dayDifference = todayDate.difference(lastDate).inDays;
          if (dayDifference == 1) {
            streak++;
          } else if (dayDifference > 1) {
            streak = 1;
          }
        }
        profile['streak'] = streak;
        profile['lastLogin'] = FieldValue.serverTimestamp();
      }

      transaction.set(docRef, profile, SetOptions(merge: true));
    });
  }

  static Future<Map<String, dynamic>?> getPlayerData() async {
    final String? userId = uid;
    if (userId == null) return null;

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _userDoc(userId).get();
    if (!snapshot.exists) return null;
    return snapshot.data();
  }

  static Stream<Map<String, dynamic>?> streamPlayerData() {
    final String? userId = uid;
    if (userId == null) return Stream<Map<String, dynamic>?>.value(null);

    return _userDoc(userId).snapshots().map(
        (DocumentSnapshot<Map<String, dynamic>> snapshot) => snapshot.data());
  }

  static Stream<Map<String, dynamic>?> playerDataStream() => streamPlayerData();

  static Future<void> updatePlayerData(Map<String, dynamic> data) async {
    final String? userId = uid;
    if (userId == null) throw StateError('User belum login');

    await _userDoc(userId).update(<String, dynamic>{
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    final normalized = displayName.trim();
    if (user == null) throw StateError('User belum login');
    if (normalized.isEmpty) {
      throw ArgumentError.value(displayName, 'displayName');
    }

    await user.updateDisplayName(normalized);
    await updatePlayerData(<String, dynamic>{'displayName': normalized});
  }

  static Future<void> addCoins(int amount) async {
    final String? userId = uid;
    if (userId == null || amount == 0) return;

    await _userDoc(userId).update(<String, dynamic>{
      'coins': FieldValue.increment(amount),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static const List<int> _xpPerLevel = <int>[
    0,
    100,
    250,
    450,
    700,
    1000,
    1400,
    1900,
    2500,
    3200,
  ];

  static int levelFromXp(int xp) {
    int level = 1;
    for (int i = 0; i < _xpPerLevel.length; i++) {
      if (xp >= _xpPerLevel[i]) {
        level = i + 1;
      } else {
        break;
      }
    }
    return level;
  }

  static Future<void> addXp(int amount) async {
    final String? userId = uid;
    if (userId == null || amount <= 0) return;

    await _db.runTransaction((Transaction transaction) async {
      final DocumentReference<Map<String, dynamic>> ref = _userDoc(userId);
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(ref);
      if (!snapshot.exists) {
        return;
      }

      final int currentXp = (snapshot.data()?['xp'] as num?)?.toInt() ?? 0;
      final int newXp = currentXp + amount;

      transaction.update(ref, <String, dynamic>{
        'xp': newXp,
        'level': levelFromXp(newXp),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> updateStreak() async {
    final String? userId = uid;
    if (userId == null) throw StateError('User belum login');

    final DocumentReference<Map<String, dynamic>> docRef = _userDoc(userId);

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(docRef);
      if (!snapshot.exists) return;

      final Map<String, dynamic> data = snapshot.data() ?? <String, dynamic>{};
      final int streak = (data['streak'] as num?)?.toInt() ?? 0;
      final Timestamp? lastLogin = data['lastLogin'] as Timestamp?;

      int newStreak = 1;
      if (lastLogin != null) {
        final DateTime last = lastLogin.toDate();
        final DateTime now = DateTime.now();
        final DateTime today = DateTime(now.year, now.month, now.day);
        final DateTime lastDay = DateTime(last.year, last.month, last.day);
        final int diff = today.difference(lastDay).inDays;

        if (diff == 0) {
          newStreak = streak == 0 ? 1 : streak;
        } else if (diff == 1) {
          newStreak = streak + 1;
        }
      }

      transaction.update(docRef, <String, dynamic>{
        'streak': newStreak,
        'lastLogin': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> saveGameResult({
    required String levelId,
    required int score,
    required int xpGained,
    required int coinsGained,
    required bool isCompleted,
  }) async {
    final String? userId = uid;
    if (userId == null) return;

    final DocumentReference<Map<String, dynamic>> userRef = _userDoc(userId);
    final DocumentReference<Map<String, dynamic>> resultRef =
        userRef.collection('gameResults').doc();

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(userRef);
      if (!snapshot.exists) return;

      final Map<String, dynamic> data = snapshot.data() ?? <String, dynamic>{};
      final int currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      final int currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
      final int newXp = currentXp + xpGained;
      final int newCoins = (currentCoins + coinsGained).clamp(0, 1 << 31);

      transaction.set(resultRef, <String, dynamic>{
        'levelId': levelId,
        'score': score,
        'xpGained': xpGained,
        'coinsGained': coinsGained,
        'isCompleted': isCompleted,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(userRef, <String, dynamic>{
        'xp': newXp,
        'level': levelFromXp(newXp),
        'coins': newCoins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> selectCharacter(String characterId) async {
    final String normalized = characterId.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw ArgumentError.value(characterId, 'characterId');
    }
    await updatePlayerData(<String, dynamic>{
      'selectedCharacter': normalized,
    });
  }

  static bool isValidChallengeResult({
    required int level,
    required bool passed,
    required int score,
  }) {
    if (!passed || level < 1 || level > 3 || score < 0 || score > 100) {
      return false;
    }
    if (level == 3) return score >= 80;
    return score == 100;
  }

  static Future<bool> recordChallengeResult({
    required int level,
    required bool passed,
    required int score,
  }) async {
    if (!isValidChallengeResult(level: level, passed: passed, score: score)) {
      return false;
    }

    final String? userId = uid;
    if (userId == null) throw StateError('User belum login');

    final DocumentReference<Map<String, dynamic>> userRef = _userDoc(userId);
    final DocumentReference<Map<String, dynamic>> resultRef =
        userRef.collection('gameResults').doc();
    final int xpReward = switch (level) {
      1 => 100,
      2 => 150,
      3 => 200,
      _ => 0,
    };
    final int coinReward = switch (level) {
      1 => 50,
      2 => 75,
      3 => 100,
      _ => 0,
    };
    final String badge = switch (level) {
      1 => 'logic_starter',
      2 => 'zero_bug_run',
      3 => 'predict_master',
      _ => '',
    };

    return _db.runTransaction<bool>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await transaction.get(userRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw StateError('Profil pemain tidak ditemukan');
      }

      final Map<String, dynamic> data = snapshot.data()!;
      final List<int> completedLevels = (data['completedLevels'] as List? ?? [])
          .whereType<num>()
          .map((num value) => value.toInt())
          .toList();
      final int unlockedLevel = (data['unlockedLevel'] as num?)?.toInt() ?? 1;
      if (completedLevels.contains(level) || level > unlockedLevel) {
        return false;
      }

      final int currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      final int newXp = currentXp + xpReward;
      final int nextUnlockedLevel =
          level < 5 && level >= unlockedLevel ? level + 1 : unlockedLevel;

      transaction.update(userRef, <String, dynamic>{
        'xp': newXp,
        'level': levelFromXp(newXp),
        'coins': FieldValue.increment(coinReward),
        'unlockedLevel': nextUnlockedLevel,
        'completedLevels': FieldValue.arrayUnion(<int>[level]),
        'badges': FieldValue.arrayUnion(<String>[badge]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(resultRef, <String, dynamic>{
        'level': level,
        'score': score,
        'passed': passed,
        'xpGained': xpReward,
        'coinsGained': coinReward,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  static Future<void> deletePlayerData() async {
    final String? userId = uid;
    if (userId == null) throw StateError('User belum login');
    await _userDoc(userId).delete();
  }
}
