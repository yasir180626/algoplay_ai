# AI Declaration — AlgoPlay AI

Dokumen ini menjelaskan penggunaan kecerdasan buatan (AI) sebagai alat bantu dalam pengembangan, pengujian teknis, penelusuran kesalahan, dan dokumentasi aplikasi AlgoPlay AI (`com.example.algoplay_ai`). Pengembang tetap memegang tanggung jawab penuh untuk memahami, memeriksa, menguji, menyesuaikan kode, serta memastikan keakuratan seluruh dokumentasi yang dikumpulkan.

- **Nama:** Muhamad Yasir
- **NPM:** 2413025006
- **Kelas:** PTI 2024B
- **Program Studi:** Pendidikan Teknologi Informasi, FKIP Universitas Lampung
- **Terakhir Diperbarui:** 24 Desember 2026

---

## 1. Alat AI yang Digunakan

### A. Alat Bantu Pengembangan (Asisten Koding, AI Agent, dan Dokumentasi)

- **Gemini (Google):** digunakan untuk diskusi arsitektur dan teknis, troubleshooting error Dart/Gradle/PowerShell, penyusunan skrip pembersihan referensi plugin lama dan patch kompatibilitas konstruktor, diagnostik ADB/Logcat pada perangkat fisik, perencanaan prioritas rilis UAS, penyusunan prosedur backup dan pemeriksaan Git, serta pembaruan dokumentasi.

- **Antigravity (AI Coding Agent):** digunakan untuk menerapkan perubahan kode Flutter pada finalisasi UX lobi (penyembunyian menu ganti API EMO AI, dialog Logout dan Keluar, layanan BGM lobi, serta pengaturan skala analog dan opasitas tombol), pembersihan file cadangan (`.bak`), audit kode terhadap kunci API dan file berukuran besar, serta penyusunan draf `README.md` dan `LAPORAN_UAS_DRAFT.md`.

- **GitHub Copilot (AI Agent):** digunakan sebagai asisten coding dan AI agent di editor/IDE untuk membantu penulisan, penyempurnaan, penelusuran kesalahan sintaks/tipe data, serta penyesuaian kode Flutter/Dart maupun skrip pendukung secara iteratif.

- **ChatGPT / GPT (OpenAI):** digunakan untuk diskusi teknis, memahami dan menelaah struktur widget Flutter/Dart, membahas penggunaan `SharedPreferences`, menganalisis pesan kesalahan, serta membantu menyusun draf awal deklarasi AI dan dokumentasi. ChatGPT juga digunakan untuk:
  - Membahas konfigurasi Flutter, Android SDK, Gradle, Kotlin, Java, dan NDK agar proyek dapat dikompilasi dan dijalankan pada perangkat Android.
  - Menganalisis permasalahan integrasi Flutter dengan Unity, termasuk penggunaan paket `flutter_unity_widget_2` dan pembahasan migrasi ke komunikasi native melalui `MethodChannel`.
  - Menelaah pemanggilan konstruktor `UnityGameScreen` dan keterkaitan parameter `selectedCharacter` serta `level` dengan halaman pemanggil.
  - Menjelaskan bahwa penyimpanan `SharedPreferences` pada Flutter dan `PlayerPrefs` pada Unity merupakan mekanisme penyimpanan yang berbeda, sehingga sinkronisasi karakter perlu dilakukan melalui komunikasi antarmuka Flutter–Unity.
  - Menelaah alur pemilihan karakter `Timo` dan `Milo`, termasuk fungsi `CharacterStateService`, `CharacterSwitcher.cs`, dan `GameManager.cs`.
  - Membantu meninjau dan menyusun penyesuaian kode `CharacterSwitcher.cs` agar dapat menerima pilihan karakter melalui fungsi `SetCharacter(string characterName)`.
  - Membantu meninjau dan menyusun penyesuaian `GameManager.cs` agar pilihan karakter dapat diteruskan ke `CharacterSwitcher`, disimpan melalui `PlayerPrefs`, dan diterapkan pada objek karakter di Unity.
  - Membahas pengaturan orientasi layar Android dan Unity, termasuk kemungkinan konflik antara penguncian orientasi di Flutter dan pengaturan Auto Rotation pada Unity Player Settings.
  - Menganalisis masalah kontrol layar sentuh Unity, seperti analog, tombol lari, dan lompat, dengan menelaah hierarki UI, koneksi event `VirtualInput`, serta skrip `MobileDisableAutoSwitchControls.cs`.
  - Membantu menyusun langkah pemeriksaan konfigurasi Unity, referensi objek Inspector, spawn point level, dan pesan pada Unity Console.
  - Membantu menentukan prioritas pengerjaan UAS, membedakan fitur yang perlu distabilkan dari fitur yang masih dapat ditempatkan pada roadmap pengembangan berikutnya.

### B. Fitur AI di Dalam Aplikasi (Bukan Alat Bantu Penulisan Kode)

Selain penggunaan AI selama proses pengembangan, aplikasi AlgoPlay AI sendiri mengintegrasikan fitur tutor cerdas (EMO AI) berbasis multi-provider API (Gemini, OpenAI GPT, DeepSeek, dan OpenRouter) dengan mekanisme fallback. Fitur ini merupakan bagian dari fungsionalitas aplikasi dan terpisah dari penggunaan AI sebagai asisten pengembangan.

---

## 2. Bentuk Bantuan AI

Aktivitas pengembangan dan dokumentasi yang dibantu AI meliputi:

- Menelaah struktur widget Flutter, manajemen state, dan alur pemilihan karakter (`Timo` dan `Milo`) agar tersinkronisasi antara lobi Flutter dan Unity.
- Membantu penulisan, refactoring ringan, dan perbaikan error kode langsung di editor/IDE menggunakan GitHub Copilot (AI Agent) dan diskusi solusi melalui ChatGPT / GPT.
- Membantu menganalisis komunikasi Flutter–Unity, termasuk pembahasan migrasi dari plugin `flutter_unity_widget_2` menuju custom native `MethodChannel` (`algoplay/unity_bridge`) dengan komponen `MainActivity.kt`, `UnityBridgeHolder`, `unity_bridge_service.dart`, dan `UnityGameScreen`.
- Membantu memperbaiki error kompilasi Dart akibat ketidakcocokan parameter konstruktor `UnityGameScreen` (`selectedCharacter` dan `level`) yang dipanggil dari `main_menu_screen.dart` dan `map_screen.dart`.
- Membantu membahas konfigurasi Android dan Unity, termasuk Gradle, Kotlin, Java, NDK, Android SDK, serta dependensi yang diperlukan untuk proses build.
- Membantu menyusun perintah PowerShell untuk memeriksa sisa referensi plugin lama, membuat cadangan proyek ke drive eksternal (`G:\`), serta menyambungkan dan membaca log ADB/Logcat dari perangkat fisik 23124RA7EO (Android 15 / API 35).
- Membantu menelaah mekanisme sinkronisasi karakter Flutter dan Unity, termasuk penggunaan `SharedPreferences`, `PlayerPrefs`, `CharacterStateService`, `CharacterSwitcher`, dan `GameManager`.
- Membantu meninjau fungsi `SetCharacter(string characterName)` pada `CharacterSwitcher.cs` serta penyesuaian `GameManager.cs` untuk menerapkan karakter yang dipilih.
- Membantu menerapkan dan mengevaluasi perbaikan UX lobi:
  - Menyembunyikan menu pengaturan ganti API EMO AI pada antarmuka lobi tanpa menghapus service internal.
  - Menambahkan menu Logout / Ganti Akun dan Keluar Aplikasi beserta dialog konfirmasi (`AlertDialog`).
  - Menyiapkan layanan BGM lobi yang dapat diatur melalui `SharedPreferences` (berjalan aman meski file `.mp3` pada `assets/audio/bgm/` bersifat opsional).
  - Menambahkan pengaturan skala analog (`joystick_scale`: `0.7`–`1.4`) dan opasitas tombol (`control_opacity`: `0.3`–`1.0`) yang disimpan melalui `SharedPreferences`.
- Membantu membahas pengaturan orientasi landscape pada aplikasi Flutter dan Unity, termasuk pengaturan Default Orientation serta Auto Rotation pada Unity Player Settings.
- Membantu menelusuri masalah kontrol mobile Unity melalui pemeriksaan `UI_TouchScreenInput`, event `VirtualInput.VirtualMove`, `VirtualInput.VirtualLook`, `VirtualInput.VirtualJump`, dan `VirtualInput.VirtualSprint`.
- Membantu merapikan repositori untuk GitHub (menghapus file `.bak`, memeriksa `.gitignore` terhadap `build/`, `.dart_tool/`, dan `android/unityLibrary/build/`, audit potensi hardcoded API key, serta pemeriksaan file berukuran besar).
- Membantu menyusun `README.md`, `LAPORAN_UAS_DRAFT.md`, rancangan Roadmap v2.0, dan memperbarui `AI_DECLARATION.md`.
- Membantu menentukan batasan pengerjaan UAS dengan memprioritaskan stabilitas aplikasi, pengujian fitur inti, dokumentasi, repositori, dan bukti pengujian dibandingkan penambahan fitur besar yang belum selesai.

---

## 3. Contoh Prompt

Sebagian prompt berikut diringkas untuk menjelaskan konteks penggunaan secara akurat (bukan seluruhnya kutipan kata demi kata dari riwayat percakapan):

1. **Pencarian Sisa Referensi Migrasi Plugin dan Perbaikan Kompilasi Dart (Gemini)**

   > Bantu perbaiki perintah PowerShell untuk mencari sisa referensi `flutter_unity_widget_2`, `UnityWidgetController`, dan `UnityWidget` di `lib/` serta `android/`, lalu perbaiki error `No named parameter with the name 'selectedCharacter'` dan `'level'` pada pemanggilan `UnityGameScreen`.

2. **Pemilihan Karakter dan Penyimpanan Preferensi Lokal (`SharedPreferences`) (ChatGPT / GPT)**

   > Bantu perbaiki kode Flutter pada halaman pemilihan karakter agar karakter yang dipilih dapat ditandai, disimpan menggunakan `SharedPreferences`, dan ditampilkan kembali ketika pengguna membuka halaman menu utama maupun Unity. Jelaskan juga perbedaan penyimpanan karakter pada Flutter dan Unity serta cara menyinkronkannya melalui komunikasi bridge.

3. **Asistensi Pengeditan dan Perbaikan Kode di Editor (GitHub Copilot AI Agent)**

   > Periksa file Flutter/Dart yang sedang dibuka, bantu perbaiki error atau peringatan pada widget dan konstruktor terkait, serta sesuaikan perubahan tanpa memutus integrasi halaman lain yang sudah berjalan.

4. **Diagnostik Koneksi Perangkat dan Logcat (Gemini)**

   > Bantu periksa koneksi wireless ADB ke perangkat 23124RA7EO dan berikan perintah `logcat` untuk memantau tag `UnityBridgeHolder`, `Unity`, `flutter`, dan `FATAL EXCEPTION` saat menguji aplikasi.

5. **Finalisasi UX Lobi, Kebersihan Repo, dan Dokumentasi UAS (Antigravity)**

   > Pada proyek Flutter + Unity di `C:\algoplay_ai`, sembunyikan pengaturan ganti API EMO AI dari lobi, tambahkan menu Logout dan Keluar dengan pop-up konfirmasi, siapkan layanan BGM lobi serta slider ukuran analog dan opasitas tombol berbasis `SharedPreferences`, audit API key dan file besar untuk GitHub, lalu susun `README.md` dan `LAPORAN_UAS_DRAFT.md` tanpa menyentuh `android/unityLibrary/` maupun `MainActivity.kt`.

6. **Analisis Pesan Kesalahan dan Peringatan Build (ChatGPT / GPT & Gemini)**

   > Bantu analisis keluaran `flutter analyze` dan log Gradle berikut. Bedakan antara error fatal yang menggagalkan build dengan peringatan atau catatan deprecation yang masih aman untuk rilis saat ini.

7. **Penyesuaian Sinkronisasi Karakter Flutter–Unity (ChatGPT / GPT)**

   > Periksa alur pemilihan karakter Timo dan Milo dari Flutter sampai ke Unity. Telaah `CharacterStateService`, `CharacterSwitcher.cs`, dan `GameManager.cs`. Pastikan karakter yang dipilih dapat dikirim melalui bridge, disimpan di Unity, dan diterapkan pada model karakter serta Animator.

8. **Pemeriksaan Orientasi Layar dan Kontrol Mobile Unity (ChatGPT / GPT)**

   > Bantu analisis mengapa aplikasi Unity yang ditampilkan di dalam aplikasi Flutter masih dapat berputar ke orientasi portrait dan mengapa analog, tombol lari, serta tombol lompat tidak muncul. Periksa pengaturan orientasi Unity, hierarki UI, event VirtualInput, dan skrip `MobileDisableAutoSwitchControls.cs` sebelum menyarankan perubahan kode.

---

## 4. Bagian yang Dibantu AI dan Pemeriksaan Pengembang

| Area / Komponen | Bantuan AI | Tanggung Jawab dan Pemeriksaan Pengembang |
|---|---|---|
| Flutter dan Dart UI | Saran struktur widget dan perbaikan melalui ChatGPT/GPT dan GitHub Copilot (AI Agent); implementasi UX lobi melalui Antigravity; patching konstruktor melalui Gemini. | Menelaah logika kode, menyesuaikan nama layar/route asli proyek, serta memastikan UI berjalan sesuai kebutuhan di layar HP. |
| Flutter–Unity Bridge (`algoplay/unity_bridge`) | Membantu analisis komunikasi Flutter–Unity, migrasi dari `flutter_unity_widget_2`, penyesuaian `UnityGameScreen`, dan pembahasan `UnityBridgeHolder`. | Memverifikasi komunikasi bridge pada kode aktual, menjaga integritas `MainActivity.kt` dan `unityLibrary`, serta menguji komunikasi langsung pada perangkat. |
| Sinkronisasi Karakter | Membantu menelaah `CharacterStateService`, `CharacterSwitcher.cs`, `GameManager.cs`, serta perbedaan penyimpanan Flutter `SharedPreferences` dan Unity `PlayerPrefs`. | Memastikan karakter yang dipilih di lobi benar-benar sama dengan karakter yang muncul dalam permainan, termasuk animasi dan perpindahan scene. |
| Penyimpanan Lokal (`SharedPreferences`) | Penjelasan pola simpan/muat preferensi karakter, BGM lobi, `joystick_scale`, dan `control_opacity`. | Memverifikasi nilai tersimpan saat aplikasi ditutup dan dibuka kembali, serta mencatat integrasi visual penuh ke Canvas Unity sebagai target v2.0 apabila kontrol berada di dalam Unity. |
| Unity Scene dan Kontrol Mobile | Membantu menganalisis referensi objek Inspector, spawn point level, orientasi layar, hierarki UI, serta event pada `UI_TouchScreenInput`. | Menguji seluruh scene dan kontrol pada perangkat fisik, memastikan objek yang direferensikan tidak hilang saat pergantian scene, serta memastikan tombol benar-benar dapat digunakan. |
| Keamanan dan Kebersihan Repositori | Pembuatan perintah audit file `.bak`, pengecekan pola kunci API (`sk-`, `gsk_`, `AIza`), aturan `.gitignore`, dan pemeriksaan ukuran file GitHub. | Meninjau hasil `git status`, memastikan tidak ada API key aktif milik layanan LLM maupun file berukuran terlalu besar yang terunggah ke GitHub. |
| Dokumentasi (`README.md`, `LAPORAN_UAS_DRAFT.md`, `AI_DECLARATION.md`) | Membantu menyusun kerangka, redaksi teknis, serta pemisahan fitur v1.0 dan Roadmap v2.0. | Memeriksa agar seluruh klaim fitur sesuai kondisi aktual repositori, melengkapi tautan APK/GitHub serta screenshot asli dari 23124RA7EO, dan memastikan tidak ada fitur v2.0 yang diklaim selesai. |

---

## 5. Pemeriksaan, Penyesuaian Manual, dan Catatan Pengujian

Sebelum menerima saran AI atau mengunggah kode ke repositori, pengembang melakukan pemeriksaan berikut:

1. Membuat cadangan kode sumber (`lib/`, `assets/`, `pubspec.yaml`, `pubspec.lock`, `.gitignore`, dan referensi file Android penting) ke `G:\algoplay_ai_backup_2026-12-24` sebelum menerapkan perubahan besar.

2. Membaca, memahami, dan menyesuaikan kode yang disarankan agar cocok dengan struktur proyek `C:\algoplay_ai` serta dependensi yang terpasang.

3. Memeriksa kebersihan referensi `flutter_unity_widget_2`, `UnityWidgetController`, `UnityWidget`, dan `com.xraph.plugin` pada `lib/` serta `android/`.

4. Menjalankan aplikasi hasil build pada perangkat fisik 23124RA7EO (Android 15, API 35) dan memeriksa keluaran log:
   - Sudah diverifikasi berjalan: kompilasi dan instalasi debug APK ke 23124RA7EO, aplikasi dapat dijalankan tanpa crash fatal saat aktif, serta sesi login tetap bertahan setelah aplikasi dimulai ulang.
   - Proses penyesuaian sinkronisasi karakter Flutter–Unity telah dibahas dan kode `CharacterSwitcher.cs` serta `GameManager.cs` telah ditelaah dan disesuaikan. Pengujian akhir pada perangkat tetap diperlukan untuk memastikan seluruh kondisi karakter dan perpindahan scene berjalan konsisten.
   - Tetap perlu verifikasi manual akhir sebelum pengumpulan final: pengujian layar Settings terbaru (hilangnya opsi ganti API EMO AI, fungsi dialog Logout/Keluar, dan persistensi slider analog/opasitas), kunci orientasi landscape di scene Playground saat Auto-Rotate aktif, verifikasi penyimpanan profil/XP/coins/badges di Firestore, serta alur kelulusan Level 1 untuk membuka Level 2 di Maps.
   - Kontrol analog, tombol lari, dan lompat pada Unity masih perlu diperiksa langsung. Koneksi event pada `UI_TouchScreenInput` telah ditelaah, tetapi penyebab kontrol tidak muncul belum dapat dipastikan hanya dari log `KeyboardMouse`.

5. Membedakan error fatal dari peringatan pengembangan:
   - Peringatan Kotlin Gradle Plugin (KGP) pada `flutter_tts` bersifat peringatan kompatibilitas versi mendatang Flutter, bukan error kompilasi saat ini.
   - Catatan Java compiler deprecated/unchecked pada `UnityPlayerActivity.java` dan `cloud_firestore` bukan kegagalan build.
   - Catatan deprecation terkait `withOpacity` dari pengembangan sebelumnya perlu merujuk pada hasil `flutter analyze` terbaru.

6. Mencatat setiap perubahan ke repositori menggunakan pesan commit Git yang jelas serta menyusun tautan unduh APK secara terpisah bila diperlukan (Google Drive / GitHub Releases).

7. Melakukan pengujian ulang setelah perubahan kode, khususnya pada perangkat Android fisik, karena keberhasilan kompilasi tidak secara otomatis menjamin seluruh fitur berjalan sesuai harapan.

---

## 6. Keterbatasan dan Risiko

- Saran AI (termasuk AI agent di editor/IDE) dapat tidak sesuai dengan versi Flutter, Unity 6.6, dependensi Android, atau struktur folder lokal sehingga selalu memerlukan pemeriksaan manual.
- Kode yang lolos kompilasi atau `flutter analyze` belum tentu bebas kendala saat dijalankan pada perangkat fisik (termasuk manajemen memori MIUI/Android 15 dan koneksi wireless ADB).
- AI berpotensi mengasumsikan suatu fitur sudah tersedia padahal masih berstatus rencana; oleh karena itu fitur berskala besar seperti dunia kastil dan rumah pedesaan, NPC desa (`NavMeshAgent`), hewan hutan, minimap `RenderTexture`, bar HP karakter, drag kamera tanpa tombol mata, dan sistem petunjuk misi ala RPG secara tegas ditempatkan sebagai Rencana Pengembangan v2.0.
- Integrasi Flutter–Unity memerlukan pengujian tersendiri karena komunikasi bridge, siklus hidup Unity, perpindahan scene, penyimpanan karakter, dan pengaturan orientasi dapat menimbulkan masalah meskipun aplikasi berhasil dikompilasi.
- Tidak memasukkan kata sandi, kredensial pribadi, maupun token API berbayar ke dalam prompt atau repositori publik.
- File BGM `.mp3` pada `assets/audio/bgm/` bersifat opsional dan memerlukan pengecekan lisensi/kredit aset jika diaktifkan pada repositori publik.

---

## 7. Pernyataan Integritas Akademik

Saya menyatakan bahwa AI digunakan secara transparan sebagai alat bantu selama proses pengembangan, penelusuran kesalahan, dan dokumentasi aplikasi AlgoPlay AI. Seluruh saran AI tidak langsung diterima sebagai hasil akhir tanpa proses penelaahan, penyesuaian, dan pengujian. Saya bertanggung jawab penuh atas pemahaman kode yang dikumpulkan, kejujuran laporan serta status fitur dibandingkan kondisi aktual repositori, keamanan kredensial, dan penjelasan atas bagian yang dibantu AI beserta penyesuaian manualnya.

Nama: Muhamad Yasir  
NPM: 2413025006  
Kelas: PTI 2024B  
Tanggal: 24 Desember 2026