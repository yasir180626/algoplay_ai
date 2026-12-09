import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'utils/fullscreen_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Kunci orientasi landscape dan aktifkan immersive fullscreen
  await FullscreenHelper.initAppDisplay();

  runApp(const AlgoPlayApp());
}

class AlgoPlayApp extends StatelessWidget {
  const AlgoPlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AlgoPlay AI',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
      ),
      home: const SplashScreen(),
    );
  }
}
