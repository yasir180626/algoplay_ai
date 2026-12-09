import 'package:flutter/services.dart';

/// Helper untuk mengaktifkan mode fullscreen immersive di seluruh aplikasi.
///
/// Gunakan [enableFullscreen] di setiap [initState] screen, atau cukup
/// panggil sekali dari [main()] dan gunakan [SystemUiOverlayStyle.dark] via
/// [AnnotatedRegion] agar tidak perlu memanggil ulang setiap navigasi.
class FullscreenHelper {
  FullscreenHelper._();

  /// Menyembunyikan status bar dan navigation bar Android secara immersive.
  ///
  /// Mode [SystemUiMode.immersiveSticky]: system bar tersembunyi, dan ketika
  /// user swipe dari tepi layar, bar muncul sementara lalu menghilang lagi
  /// secara otomatis — cocok untuk aplikasi game fullscreen.
  static Future<void> enableFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Memastikan orientasi landscape (kiri & kanan) selalu aktif.
  static Future<void> setLandscapeOrientation() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  /// Inisialisasi awal: landscape + fullscreen.
  /// Panggil dari [main()] sebelum [runApp].
  static Future<void> initAppDisplay() async {
    await setLandscapeOrientation();
    await enableFullscreen();
  }
}

