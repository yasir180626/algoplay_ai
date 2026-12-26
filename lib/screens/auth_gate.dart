import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'register_screen.dart';
import 'title_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseService.authStateChanges,
      initialData: FirebaseService.currentUser,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AuthError(message: 'Status akun gagal dimuat.');
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _AuthLoading();
        }

        final user = snapshot.data;
        if (user == null) return const RegisterScreen();
        return _AuthenticatedGate(
          key: ValueKey<String>(user.uid),
          user: user,
        );
      },
    );
  }
}

class _AuthenticatedGate extends StatefulWidget {
  const _AuthenticatedGate({required this.user, super.key});

  final User user;

  @override
  State<_AuthenticatedGate> createState() => _AuthenticatedGateState();
}

class _AuthenticatedGateState extends State<_AuthenticatedGate> {
  late Future<void> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _ensureProfile();
  }

  Future<void> _ensureProfile() => FirebaseService.ensureUserProfile(
        widget.user,
        recordLogin: true,
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AuthError(
            message: 'Profil gagal dimuat. Periksa koneksi lalu coba lagi.',
            onRetry: () => setState(() => _profileFuture = _ensureProfile()),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _AuthLoading();
        }
        return const TitleScreen();
      },
    );
  }
}

class _AuthLoading extends StatelessWidget {
  const _AuthLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF071426),
      body: Center(
        child: CircularProgressIndicator(color: Colors.cyanAccent),
      ),
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071426),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
