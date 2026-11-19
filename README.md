# Aplikasi Warga SKKW Ngemplak

Aplikasi mobile Flutter untuk masyarakat **SKKW — Sistem Keamanan dan Kewaspadaan Wilayah, Kecamatan Ngemplak, Boyolali**. Warga dapat melihat skor risiko desa (RSI), mengirim laporan kejadian, melacak status laporan, dan membuka peta risiko.

Aplikasi ini hanya klien. Data dan logikanya ada di backend Laravel (`C:\Aplikasi_SKKW\skkw-ngemplak`) yang juga melayani web admin.

## Fitur

| Layar | File |
|---|---|
| Splash (cek token → Beranda / Masuk) | `splash_screen.dart` |
| Masuk & Daftar akun warga | `login_screen.dart`, `daftar_screen.dart` |
| Beranda (RSI desa, peringatan) | `beranda_screen.dart` |
| Buat Laporan (maks. 5 foto) | `buat_laporan_screen.dart` |
| Laporan Terkirim & Status Laporan | `laporan_terkirim_screen.dart`, `status_laporan_screen.dart` |
| Peta Risiko (poligon 12 desa) | `peta_screen.dart` |
| Notifikasi | `notifikasi_screen.dart` |
| Profil & Survei kepuasan | `profil_screen.dart`, `survei_screen.dart` |

Navigasi utama ada di `home_shell.dart`: navigasi bawah 4 item (Beranda, Peta, Laporan, Profil).

## Struktur

```
lib/
├── main.dart        # rute (/, /login, /home), tema, locale id_ID, redirect ke Masuk saat 401
├── core/            # config (base URL), api_client (Dio + Bearer), theme (SkkwColors), utils
├── models/          # user, region, report
├── services/        # auth, map, report, survei
├── widgets/         # common (Pill, RiskPill, StatusPill, …), brand (BrandMark)
└── screens/         # satu layar per file
test/                # widget_test.dart, wilayah_test.dart
```

## Paket utama

`dio`, `flutter_secure_storage`, `google_fonts`, `flutter_map`, `latlong2`, `geolocator`, `url_launcher`, `intl`, `image_picker`, `flutter_localizations`.

## Menjalankan

Prasyarat: Flutter SDK (Dart `^3.11.5`), MySQL menyala, dan backend Laravel sudah disiapkan (lihat [CATATAN_PENGEMBANGAN.md](CATATAN_PENGEMBANGAN.md#2-cara-login)).

1. Jalankan backend (biarkan terminal terbuka):
   ```
   cd C:\Aplikasi_SKKW\skkw-ngemplak
   php artisan serve --host=0.0.0.0 --port=8000
   ```
2. Jalankan aplikasi:
   ```
   flutter pub get
   flutter run -d chrome
   ```

### Alamat server

`lib/core/config.dart` memilih alamat otomatis:

| Platform | Base URL |
|---|---|
| Web / Windows | `http://localhost:8000/api` |
| Android (USB / emulator) | `http://127.0.0.1:8000/api` (lewat `adb reverse tcp:8000 tcp:8000`) |
| Alamat lain (HP via Wi-Fi, server hosting) | `flutter run --dart-define=API_URL=http://<ip>:8000/api` |

### Akun demo

Kata sandi semua akun: `warga12345`.

| Nama | No. HP | Desa |
|---|---|---|
| Rina Kusumawati | 081234560001 | Sobokerto |
| Budi Hartono | 081234560002 | Donohudan |
| Sri Wahyuni | 081234560003 | Ngargorejo |

## Endpoint yang dipakai

| Method | Endpoint | Service |
|---|---|---|
| POST | `/v1/login`, `/v1/register`, `/v1/logout` | `auth_service.dart` |
| GET | `/v1/me` | `auth_service.dart` |
| GET | `/public/peta` | `map_service.dart` |
| GET / POST | `/public/laporan` | `report_service.dart` |
| GET | `/public/laporan/lacak/{kode}` | `report_service.dart` |
| POST | `/public/survei` | `survei_service.dart` |

Endpoint yang belum ada di backend (laporan saya, notifikasi) dan solusi sementaranya tercatat di [CATATAN_PENGEMBANGAN.md](CATATAN_PENGEMBANGAN.md#solusi-sementara-endpoint-v1-belum-ada-di-backend).

## Verifikasi

```
flutter analyze
flutter test
```

`flutter analyze` harus bersih sebelum perubahan digabung.

## Dokumentasi lain

| File | Isi |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Aturan design system: token warna, tipografi, komponen, alur Figma → kode |
| [CHANGELOG.md](CHANGELOG.md) | Riwayat perubahan aplikasi |
| [docs/SPESIFIKASI_UML_DFD.md](docs/SPESIFIKASI_UML_DFD.md) | Bahan diagram UML & DFD versi terbaru (tanpa SOS), lengkap dengan kode PlantUML/Mermaid |
| [CATATAN_PENGEMBANGAN.md](CATATAN_PENGEMBANGAN.md) | Cara login, setup backend, dan solusi error yang pernah muncul |
| [docs/PENJELASAN_SISTEM.md](docs/PENJELASAN_SISTEM.md) | Penjelasan setiap file kode |
| [docs/ALUR_LENGKAP_DAN_PENJELASAN_KODE.md](docs/ALUR_LENGKAP_DAN_PENJELASAN_KODE.md) | Kronologi pengembangan, arsitektur, dan alur setiap fitur |
