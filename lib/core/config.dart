import 'package:flutter/foundation.dart';

class AppConfig {
  // Bisa diisi saat build: flutter run --dart-define=API_URL=http://192.168.1.10:8000/api
  static const _override = String.fromEnvironment('API_URL');

  /// Android (HP via USB & emulator): 127.0.0.1 diteruskan ke laptop oleh `adb reverse tcp:8000 tcp:8000`,
  /// yang dijalankan otomatis setiap build debug (lihat android/app/build.gradle.kts).
  /// Web (Chrome) & desktop Windows: server ada di laptop yang sama → localhost.
  /// HP lewat Wi-Fi (tanpa kabel): pakai --dart-define=API_URL dengan IP laptop.
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://127.0.0.1:8000/api';
    return 'http://localhost:8000/api';
  }

  static const appPackage = 'id.ac.upt.skkw_mobile';
}
