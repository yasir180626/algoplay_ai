import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Platform belum dikonfigurasi.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDKdS4T6uYiRJAySm6czAeRvXLP7Ahvkt8',
    appId: '1:975499875346:web:8f8b4b52c31467f22f74cb',
    messagingSenderId: '975499875346',
    projectId: 'algoplay-ai',
    authDomain: 'algoplay-ai.firebaseapp.com',
    storageBucket: 'algoplay-ai.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDKdS4T6uYiRJAySm6czAeRvXLP7Ahvkt8',
    appId: '1:975499875346:android:f08b4b52c31467f22f74cb',
    messagingSenderId: '975499875346',
    projectId: 'algoplay-ai',
    storageBucket: 'algoplay-ai.firebasestorage.app',
  );
}