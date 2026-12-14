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
      await _syncPlayerProfile(user);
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

  static Future<Map<String, dynamic>> _syncPlayerProfile(User user) async {
    final DocumentReference<Map<String, dynamic>> docRef = _userDoc(user.uid);
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await docRef.get();

    if (!snapshot.exists || snapshot.data() == null) {
      final Map<String, dynamic> initialData = <String, dynamic>{
        'uid': user.uid,
        'username': user.displayName ?? 'Coder',
        'email': user.email ?? '',
        'photoUrl': user.photoURL ?? '',
        'selectedCharacter': 'Timo',
        'level': 1,
        'xp': 0,
        'coins': 100,
        'streak': 1,
        'lastLogin': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await docRef.set(initialData, SetOptions(merge: true));
      final DocumentSnapshot<Map<String, dynamic>> created = await docRef.get();
      return created.data() ?? initialData;
    }

    await docRef.update(<String, dynamic>{
      'lastLogin': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final DocumentSnapshot<Map<String, dynamic>> updated = await docRef.get();
    return updated.data() ?? snapshot.data()!;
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
      if (!snapshot.exists) return;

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
    await updatePlayerData(<String, dynamic>{
      'selectedCharacter': characterId,
    });
  }

  static Future<void> deletePlayerData() async {
    final String? userId = uid;
    if (userId == null) throw StateError('User belum login');
    await _userDoc(userId).delete();
  }
}
