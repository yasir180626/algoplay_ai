# AlgoPlay AI

**AlgoPlay AI** adalah aplikasi game edukasi berbasis mobile (**Flutter + Unity 6.6**) yang menggabungkan petualangan 3D interaktif dengan asisten belajar kecerdasan buatan (**EMO AI**) untuk membantu pengguna memahami konsep algoritma dan pemrograman secara menyenangkan.

---

## Arsitektur Sistem

Aplikasi ini dibangun dengan arsitektur hybrid **Flutter + Unity** yang berjalan pada **Android 15 (API 35)**:

1. **Flutter (UI Lobi, Autentikasi, Pengaturan & AI Tutor)**
   - Mengelola alur autentikasi, lobi utama 3D (`model_viewer_plus`), peta dunia (`MapScreen`), profil pemain, pencapaian, serta antarmuka chat **EMO AI**.
2. **Custom MethodChannel Bridge (`algoplay/unity_bridge`)**
   - Menghubungkan Flutter dengan modul `android/unityLibrary` secara native tanpa bergantung pada plugin pihak ketiga yang tidak kompatibel dengan Unity 6.6.
   - Komponen utama: `MainActivity.kt`, `UnityBridgeHolder`, `lib/services/unity_bridge_service.dart`, dan `lib/screens/unity_game_screen.dart`.
3. **Firebase Backend**
   - **Firebase Authentication**: Login Email/Password dan Google Sign-In dengan sesi persisten (`AuthGate`).
   - **Cloud Firestore**: Menyimpan profil pemain, XP, level, koin, streak login, progres level, serta karakter aktif (`Timo` / `Milo`).
4. **EMO AI Multi-Provider Fallback**
   - Mendukung beberapa penyedia AI (Gemini, OpenAI, DeepSeek, OpenRouter) melalui `AIProviderManager` dengan mekanisme fallback otomatis.

---

## Fitur v1.0 yang Berjalan

- **Penguncian Orientasi Landscape & Immersive Fullscreen**: Seluruh layar lobi dan gameplay terkunci dalam mode landscape (`FullscreenHelper`).
- **Login Persisten & Manajemen Akun**: Autentikasi Firebase & Google Sign-In, serta fitur **Logout / Ganti Akun** dan **Keluar Aplikasi** dengan dialog konfirmasi di Pengaturan.
- **Sinkronisasi Karakter Timo / Milo**: Pemilihan karakter di lobi tersinkronisasi ke Unity melalui bridge `SetPlayerCharacter` saat memulai gameplay.
- **Lobi 3D & Peta Petualangan**: Pratinjau karakter 3D di lobi, navigasi World Map, Profil, dan Pencapaian.
- **EMO AI Tutor**: Asisten belajar interaktif dengan dukungan Text-to-Speech (`flutter_tts`) dan Speech-to-Text (`speech_to_text`).
- **Pengaturan Audio & Kontrol**:
  - Pengaturan backsound lobi (`LobbyBgmService`) yang otomatis berhenti sementara saat masuk ke `UnityGameScreen` dan lanjut kembali saat kembali ke lobi.
  - Pengaturan skala analog (`joystick_scale`: 70%–140%) dan transparansi kontrol (`control_opacity`: 30%–100%) dengan pratinjau langsung.

---

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK (Dart `>=3.0.0 <4.0.0`)
- Android Studio / Android SDK (target API 35, `arm64-v8a`)
- File konfigurasi Firebase (`android/app/google-services.json`, `lib/firebase_options.dart`) dan `gemini.env.json` (jika menggunakan AI Tutor)

### Langkah Menjalankan
```bash
# 1. Unduh dependensi Flutter
flutter pub get

# 2. Analisis kode statis
flutter analyze

# 3. Build APK Debug (arm64-v8a)
flutter build apk --debug --target-platform android-arm64

# 4. Jalankan pada perangkat fisik Android
flutter run
```

> **Catatan BGM Lobi:** Untuk menambahkan file musik latar lobi berformat `.mp3`, simpan file di `assets/audio/bgm/` lalu daftarkan pada bagian `assets:` di `pubspec.yaml`.

---

## Rilis APK & Dokumentasi Pengujian (23124RA7EO)

- **Link APK Rilis (Release v1.0.0):** [Unduh dari GitHub Releases](https://github.com/yasir180626/algoplay_ai/releases/latest)
- **Perangkat Uji Fisik:** `23124RA7EO` (Android 15 / API 35)

### Galeri Screenshot (23124RA7EO)
- `[Placeholder Screenshot 1: Halaman Login & Lobi Utama]`
- `[Placeholder Screenshot 2: Pemilihan Karakter Timo / Milo]`
- `[Placeholder Screenshot 3: Gameplay Unity 3D via algoplay/unity_bridge]`
- `[Placeholder Screenshot 4: Layar Pengaturan & EMO AI Tutor]`

---

## Roadmap Pengembangan v2.0

| No | Area | Rencana Fitur v2.0 |
|----|------|---------------------|
| 1 | Kamera Gameplay | Kontrol kamera drag langsung di layar tanpa tombol mata |
| 2 | Antarmuka Gameplay | Menu pause titik tiga di pojok layar |
| 3 | Navigasi Dunia | Minimap real-time berbasis `RenderTexture` |
| 4 | Status Karakter | Bar HP karakter dan indikator status di HUD Unity |
| 5 | Sistem Misi | Sistem misi dan penunjuk arah objektif ala Genshin Impact |
| 6 | Kontrol Analog | Sinkronisasi nilai `joystick_scale` & `control_opacity` ke Canvas Unity |
| 7 | Aset Dunia 3D | Penambahan aset low-poly kastil, desa, NPC `NavMeshAgent` patrol, dan hewan hutan |

## Unduh Aplikasi (APK Android)
- [Halaman Rilis Terbaru (v1.0.0)](https://github.com/yasir180626/algoplay_ai/releases/latest)
