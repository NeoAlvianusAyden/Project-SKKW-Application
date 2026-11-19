# Penjelasan Lengkap Sistem — Aplikasi Warga SKKW Ngemplak

Dokumen ini membahas aplikasi Flutter `apk_warga` file per file dan fungsi per fungsi, beserta potongan kode dan alasan di balik setiap keputusan.

---

## Daftar isi

1. [Gambaran umum](#1-gambaran-umum)
2. [Arsitektur & alur data](#2-arsitektur--alur-data)
3. [Paket yang dipakai](#3-paket-yang-dipakai)
4. [main.dart](#4-maindart)
5. [core/config.dart](#5-coreconfigdart)
6. [core/api_client.dart](#6-coreapi_clientdart)
7. [core/theme.dart](#7-corethemedart)
8. [core/utils.dart](#8-coreutilsdart)
9. [models/user.dart](#9-modelsuserdart)
10. [models/region.dart](#10-modelsregiondart)
11. [models/report.dart](#11-modelsreportdart)
12. [services/auth_service.dart](#12-servicesauth_servicedart)
13. [services/map_service.dart](#13-servicesmap_servicedart)
14. [services/report_service.dart](#14-servicesreport_servicedart)
15. [services/sos_service.dart](#15-servicessos_servicedart)
16. [widgets/common.dart](#16-widgetscommondart)
17. [widgets/brand.dart](#17-widgetsbranddart)
18. [screens/splash_screen.dart](#18-screenssplash_screendart)
19. [screens/login_screen.dart](#19-screenslogin_screendart)
20. [screens/daftar_screen.dart](#20-screensdaftar_screendart)
21. [screens/home_shell.dart](#21-screenshome_shelldart)
22. [screens/beranda_screen.dart](#22-screensberanda_screendart)
23. [screens/peta_screen.dart](#23-screenspeta_screendart)
24. [screens/buat_laporan_screen.dart](#24-screensbuat_laporan_screendart)
25. [screens/laporan_terkirim_screen.dart](#25-screenslaporan_terkirim_screendart)
26. [screens/status_laporan_screen.dart](#26-screensstatus_laporan_screendart)
27. [screens/sos_konfirmasi_screen.dart](#27-screenssos_konfirmasi_screendart)
28. [screens/sos_aktif_screen.dart](#28-screenssos_aktif_screendart)
29. [screens/notifikasi_screen.dart](#29-screensnotifikasi_screendart)
30. [screens/profil_screen.dart](#30-screensprofil_screendart)
31. [screens/survei_screen.dart](#31-screenssurvei_screendart)
32. [test/widget_test.dart](#32-testwidget_testdart)
33. [Ringkasan endpoint & penyimpanan lokal](#33-ringkasan-endpoint--penyimpanan-lokal)
34. [Pola kode yang berulang](#34-pola-kode-yang-berulang)
35. [Catatan & saran perbaikan](#35-catatan--saran-perbaikan)

---

## 1. Gambaran umum

**SKKW** = Sistem Keamanan dan Kewaspadaan Wilayah, Kecamatan Ngemplak, Kabupaten Boyolali. Aplikasi ini adalah sisi **warga**. Fiturnya:

| Fitur | Layar |
|---|---|
| Daftar akun & masuk | `daftar_screen`, `login_screen` |
| Melihat Indeks Risiko Desa (RSI) & peringatan dini | `beranda_screen`, `notifikasi_screen` |
| Peta risiko per desa + fasilitas umum | `peta_screen` |
| Mengirim laporan kejadian (foto + GPS) | `buat_laporan_screen`, `laporan_terkirim_screen` |
| Melacak status laporan | `status_laporan_screen` |
| Mengirim sinyal SOS darurat | `sos_konfirmasi_screen`, `sos_aktif_screen` |
| Survei kepuasan layanan | `survei_screen` |
| Profil, pengaturan, keluar | `profil_screen` |

Backend: API **Laravel** (proyek `skkw-ngemplak`), autentikasi **Sanctum** (Bearer token).

---

## 2. Arsitektur & alur data

```
┌──────────────┐   memanggil   ┌──────────────┐   memakai   ┌──────────────┐   HTTP   ┌─────────┐
│   screens/   │ ────────────► │  services/   │ ──────────► │ core/        │ ───────► │ Laravel │
│  (UI, state) │               │ (logika API) │             │ api_client   │ ◄─────── │   API   │
└──────┬───────┘               └──────┬───────┘             └──────────────┘   JSON   └─────────┘
       │ memakai                      │ mengubah JSON menjadi
       ▼                              ▼
┌──────────────┐               ┌──────────────┐
│  widgets/    │               │   models/    │
│ core/theme   │               │ (kelas data) │
│ core/utils   │               └──────────────┘
└──────────────┘
```

Aturan lapisan:
- **Layar tidak pernah memanggil `dio` langsung.** Selalu lewat service.
- **Service tidak tahu tentang UI.** Service hanya mengembalikan model atau melempar error.
- **Model hanya berisi data + `fromJson`/`toJson`.** Tidak ada logika jaringan.
- **Semua service dan `ApiClient` adalah singleton** (`ClassName.instance`), sehingga ada satu sumber data untuk seluruh aplikasi.

### State management

Aplikasi **tidak memakai** Provider/Bloc/Riverpod. Yang dipakai:
- `setState` di dalam `StatefulWidget` untuk state lokal layar.
- `ValueNotifier<AppUser?>` di `AuthService.user` untuk state global user. Layar yang butuh data user membungkus UI dengan `ValueListenableBuilder`, sehingga otomatis digambar ulang saat user berubah (login, `me()`, logout).
- `FutureBuilder` untuk data yang dimuat sekali dari API.

### Peta navigasi

```
SplashScreen ('/')
 ├── token valid ──────────────► HomeShell ('/home')
 └── tidak ada token / 401 ────► LoginScreen ('/login')
                                   └── push ► DaftarScreen ──► '/home'

HomeShell (NavigationBar 5 item, IndexedStack)
 ├── [0] BerandaScreen
 │        ├── push ► BuatLaporanScreen ── pushReplacement ► LaporanTerkirimScreen
 │        └── push ► NotifikasiScreen
 ├── [1] PetaScreen
 ├── [2] SOS ── push (fullscreenDialog) ► SosKonfirmasiScreen
 │                                         └── pushReplacement ► SosAktifScreen
 ├── [3] StatusLaporanScreen ── push ► BuatLaporanScreen
 └── [4] ProfilScreen ── push ► SurveiScreen
                     └── logout ► '/login'
```

---

## 3. Paket yang dipakai

Dari `pubspec.yaml`:

| Paket | Versi | Dipakai di | Untuk apa |
|---|---|---|---|
| `dio` | ^5.11 | `api_client`, `report_service` | Klien HTTP, interceptor, multipart upload |
| `flutter_secure_storage` | ^11.2 | `api_client`, `report_service`, `profil_screen` | Simpan token & data lokal terenkripsi (Keystore/Keychain) |
| `google_fonts` | ^8.2 | `theme` | Font Plus Jakarta Sans & JetBrains Mono |
| `flutter_map` | ^8.3 | `peta_screen` | Peta OpenStreetMap, poligon, marker |
| `latlong2` | ^0.10 | `region`, `peta_screen` | Tipe koordinat `LatLng` |
| `geolocator` | ^14.1 | `utils`, `profil_screen` | GPS & izin lokasi |
| `url_launcher` | ^6.3 | `utils` | `tel:112` & Google Maps |
| `intl` | ^0.20 | `main`, `utils` | Format tanggal Bahasa Indonesia |
| `image_picker` | ^1.2 | `buat_laporan_screen`, `report_service` | Ambil foto kamera/galeri |
| `flutter_localizations` | SDK | `main` | Teks bawaan Material dalam Bahasa Indonesia |

SDK Dart `^3.11.5`. Ini penting karena kode memakai fitur Dart baru seperti **null-aware map entry** (`'key': ?value`) dan **null-aware element** (`[?f]`), dijelaskan di bagian service.

---

## 4. `main.dart`

```dart
final navigatorKey = GlobalKey<NavigatorState>();
```
Kunci global untuk Navigator utama. Dengan ini kode di luar widget (yang tidak punya `BuildContext`) tetap bisa pindah layar, misalnya saat interceptor HTTP mendeteksi token kedaluwarsa.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
```
- `ensureInitialized()` wajib sebelum memakai `await` di `main` yang menyentuh plugin.
- `initializeDateFormatting('id_ID')` memuat data nama bulan/hari Bahasa Indonesia. Tanpa ini `DateFormat(..., 'id_ID')` di `utils.dart` akan error.

```dart
  ApiClient.instance.onUnauthorized = () {
    AuthService.instance.user.value = null;
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
  };
```
Menyambungkan callback 401. Saat server membalas "Unauthorized":
1. user global dikosongkan,
2. semua layar di stack dibuang (`(_) => false` artinya "hapus semua route"),
3. layar Masuk ditampilkan.

Callback ini didaftarkan di `main` (bukan di `ApiClient`) supaya `ApiClient` tidak bergantung pada UI atau `AuthService` — menghindari import melingkar.

```dart
class SkkwApp extends StatelessWidget {
  ...
  MaterialApp(
    navigatorKey: navigatorKey,
    theme: buildSkkwTheme(),
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID'), Locale('en')],
    localizationsDelegates: const [ GlobalMaterialLocalizations.delegate, ... ],
    initialRoute: '/',
    routes: { '/': SplashScreen, '/login': LoginScreen, '/home': HomeShell },
  )
```
- `locale` + `localizationsDelegates` membuat teks bawaan Flutter (tombol "OK"/"BATAL" dialog, date picker, tooltip) berbahasa Indonesia.
- Hanya 3 route bernama. Sesuai aturan proyek, layar lain dibuka dengan `Navigator.push(MaterialPageRoute(...))`.

---

## 5. `core/config.dart`

```dart
static const _override = String.fromEnvironment('API_URL');
```
Membaca nilai yang diberikan saat build: `flutter run --dart-define=API_URL=http://192.168.1.10:8000/api`. Nilainya dikunci saat compile (konstanta), bukan dibaca saat runtime.

```dart
static String get baseUrl {
  if (_override.isNotEmpty) return _override;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://127.0.0.1:8000/api';
  return 'http://localhost:8000/api';
}
```
Urutan prioritas:
1. **`--dart-define`** jika ada (HP lewat Wi-Fi memakai IP laptop).
2. **Android** → `127.0.0.1:8000`. Ini bekerja karena `adb reverse tcp:8000 tcp:8000` meneruskan port HP ke laptop (dijalankan otomatis oleh `android/app/build.gradle.kts` saat build debug).
3. **Web/Windows** → `localhost:8000` karena server ada di mesin yang sama.

`kIsWeb` dicek lebih dulu karena `defaultTargetPlatform` di web bisa melaporkan "android" bila dibuka dari browser HP.

```dart
static const appPackage = 'id.ac.upt.skkw_mobile';
```
Dipakai sebagai `userAgentPackageName` di peta. Server tile OpenStreetMap mewajibkan identitas aplikasi; tanpa ini tile bisa diblokir.

---

## 6. `core/api_client.dart`

### Singleton

```dart
class ApiClient {
  ApiClient._() { ... }
  static final ApiClient instance = ApiClient._();
```
Konstruktor bernama privat `_()` mencegah `ApiClient()` dibuat dari luar. Satu-satunya objek tersedia di `ApiClient.instance`. Semua service berbagi satu `Dio` dan satu storage.

### Objek Dio

```dart
final dio = Dio(BaseOptions(
  baseUrl: AppConfig.baseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 15),
  headers: {'Accept': 'application/json'},
));
```
- `baseUrl` — service cukup menulis `'/v1/login'`, bukan URL lengkap.
- `Accept: application/json` **penting untuk Laravel**: tanpa header ini, error validasi Laravel dikembalikan sebagai redirect HTML, bukan JSON 422.
- Timeout mencegah UI menunggu selamanya saat server mati.

### Interceptor

```dart
onRequest: (options, handler) async {
  final token = await storage.read(key: 'token');
  if (token != null) options.headers['Authorization'] = 'Bearer $token';
  handler.next(options);
},
```
Dijalankan **sebelum setiap request**. Token dibaca dari secure storage dan disisipkan. Service tidak pernah mengurus header otentikasi sendiri.

```dart
onError: (e, handler) async {
  if (e.response?.statusCode == 401 && !e.requestOptions.path.endsWith('/login')) {
    await storage.delete(key: 'token');
    onUnauthorized?.call();
  }
  handler.next(e);
},
```
Dijalankan saat request gagal.
- Jika **401** → token dihapus, callback `onUnauthorized` (diisi di `main.dart`) dipanggil.
- **Pengecualian `/login`**: kata sandi salah juga bisa menghasilkan 401. Tanpa pengecualian ini, user yang salah ketik kata sandi akan "dilempar" ke layar Masuk (yang sedang dibuka) dan pesan errornya hilang.
- `handler.next(e)` meneruskan error ke pemanggil, sehingga layar tetap bisa menangkapnya di `try/catch`.

### `errorMessage(Object e)`

Mengubah exception apa pun menjadi kalimat untuk ditampilkan:

```dart
if (data is Map && data['errors'] is Map) {
  final first = (data['errors'] as Map).values.first;
  if (first is List && first.isNotEmpty) return first.first.toString();
}
```
1. **Error validasi Laravel (422)** bentuknya `{"message": "...", "errors": {"phone": ["Nomor HP sudah terdaftar."]}}`. Diambil pesan pertama dari field pertama.

```dart
if (data is Map && data['message'] != null) return data['message'].toString();
```
2. **Pesan umum** dari Laravel (misal `abort(403, 'Akun dinonaktifkan')`).

```dart
if (e.response?.statusCode == 429) return 'Terlalu banyak permintaan. ...';
```
3. **Rate limit** Laravel (`throttle`).

```dart
if (e.type == DioExceptionType.connectionError || ...Timeout) return 'Tidak dapat terhubung ke server...';
```
4. **Tidak ada koneksi / server mati.**

5. Selain itu → `'Terjadi kesalahan. Coba lagi.'`

Method ini `static` sehingga layar cukup memanggil `ApiClient.errorMessage(e)`.

---

## 7. `core/theme.dart`

### `SkkwColors`

Kumpulan konstanta warna (token). Layar dilarang menulis `Color(0xFF...)` baru; semua mengambil dari sini.

| Token | Hex | Peran |
|---|---|---|
| `navy900` | `#0B2240` | AppBar, header Masuk/Daftar |
| `navy700` | `#16396B` | Warna utama: tombol, fokus |
| `navy500` | `#2F5E9E` | Ikon sekunder |
| `navy100` | `#E4ECF6` | Latar terpilih |
| `amber500` | `#F5A524` | Aksen merek |
| `amber100` | `#FEF3DC` | Latar peringatan lembut |
| `sos` | `#B42318` | Merah darurat |
| `ink` / `inkMuted` | `#0E1A2B` / `#526073` | Teks utama / sekunder |
| `line` | `#D9E0E8` | Border |
| `ground` / `surface` | `#F3F5F8` / `#FFFFFF` | Latar layar / kartu |
| `riskAman` … `riskKritis` | hijau → merah tua | Skala RSI |

### Fungsi skala risiko

```dart
static Color riskColor(int score) {
  if (score >= 85) return riskKritis;
  if (score >= 65) return riskTinggi;
  if (score >= 40) return riskSedang;
  return riskAman;
}
```
Ambang: **≥85 Kritis, ≥65 Tinggi, ≥40 Sedang, <40 Aman.** `riskLabel` memakai ambang yang sama untuk teks.

```dart
static (Color, Color) riskPill(int score) { ... }
```
Mengembalikan **record** Dart 3 berisi dua warna `(latar, teks)`. Pemanggil membongkarnya dengan `final (bg, fg) = SkkwColors.riskPill(score);`. Warna latar dibuat pucat dan teksnya gelap agar kontras cukup.

### `monoStyle()`

```dart
TextStyle monoStyle({double size = 13, FontWeight weight = FontWeight.w600, Color? color}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color ?? SkkwColors.ink);
```
Font monospace untuk ID laporan, koordinat, dan stopwatch SOS — setiap karakter selebar sama sehingga angka tidak "bergoyang" saat berubah dan kode mudah dibaca.

### `buildSkkwTheme()`

Membangun `ThemeData` sekali untuk seluruh aplikasi:

1. **`ColorScheme.fromSeed`** dari `navy700`, lalu menimpa `primary`, `secondary` (amber), `error` (sos), `surface`. Komponen Material 3 (Switch, Slider, Checkbox, progress) otomatis memakai warna ini.
2. **Tipografi**: `GoogleFonts.plusJakartaSansTextTheme` lalu ukuran & ketebalan disesuaikan desain Figma:
   - `headlineMedium` 28/800, `titleLarge` 20/700, `titleMedium` 16/700,
   - `bodyLarge`/`bodyMedium` 15/500, `bodySmall` 13/500 abu,
   - `labelSmall` 11/700 spasi 0.8 (untuk `SectionLabel`).
3. **AppBar**: latar navy900, teks putih, elevasi 0.
4. **Card**: putih, elevasi 0, border `line`, radius 16, `margin: zero` (jarak diatur manual oleh layar).
5. **ElevatedButton**: navy700, tinggi minimum 52 (`Size.fromHeight` = lebar penuh), radius 14. Saat disabled tetap navy setengah transparan, bukan abu-abu.
6. **OutlinedButton**: border `line` 1.5, radius 14.
7. **Chip**: latar terpilih navy100, radius 12.
8. **Input**: terisi putih, padding 16, border `line` 1.5 → navy saat fokus → merah saat error.
9. **NavigationBar**: putih, indikator navy100.

Hasilnya, di layar cukup menulis `ElevatedButton(onPressed: ..., child: Text('Kirim'))` dan tampilannya sudah sesuai desain.

---

## 8. `core/utils.dart`

### Konversi angka

```dart
double toDouble(dynamic v) => v == null ? 0 : double.parse(v.toString());
double? toDoubleOrNull(dynamic v) => v == null ? null : double.tryParse(v.toString());
int toInt(dynamic v) => v == null ? 0 : (num.tryParse(v.toString()) ?? 0).round();
```
Laravel sering mengirim kolom `decimal` sebagai **string** (`"-7.5310000"`) dan kadang angka sebagai string (`"72"`). Dengan `.toString()` lalu parse, ketiga kemungkinan (int, double, string) ditangani. `toInt` memakai `num.tryParse(...).round()` supaya `"72.6"` menjadi `73` dan teks tak valid menjadi `0`, bukan crash.

### Aksi luar aplikasi

```dart
Future<void> telepon112() => launchUrl(Uri.parse('tel:112'));
```
Membuka aplikasi telepon dengan nomor 112 terisi (user masih harus menekan panggil).

```dart
Future<void> bukaArah(double lat, double lng) => launchUrl(
  Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
  mode: LaunchMode.externalApplication,
);
```
URL resmi Google Maps untuk rute. `externalApplication` membuka aplikasi Maps, bukan WebView di dalam aplikasi.

### Tanggal

```dart
DateTime? parseDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
```
Laravel mengirim waktu UTC (`2026-10-05T07:30:00.000000Z`); `.toLocal()` mengubahnya ke WIB.

```dart
String formatTanggal(DateTime? d) =>
    d == null ? '-' : DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(d);
```
Hasil: `5 Okt 2026, 14.30` (titik sebagai pemisah jam sesuai ejaan baku).

```dart
String waktuRelatif(DateTime? d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return DateFormat('d MMM yyyy', 'id_ID').format(d);
}
```
Lebih dari seminggu kembali ke tanggal biasa.

### `ambilLokasi()`

```dart
Future<Position> ambilLokasi() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Layanan lokasi (GPS) belum aktif.';
  }
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
    throw 'Izin lokasi ditolak. Aktifkan di pengaturan aplikasi.';
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
    );
  } catch (_) {
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return last;
    throw 'Lokasi belum didapat. Coba di tempat terbuka.';
  }
}
```
Langkah:
1. Cek GPS menyala.
2. Cek izin; jika belum pernah ditanya → minta izin (muncul dialog sistem).
3. Ditolak → lempar pesan.
4. Ambil posisi akurasi tinggi, maksimal 15 detik.
5. Jika timeout (misal di dalam gedung) → pakai **posisi terakhir yang diketahui** sebagai cadangan. Untuk SOS, lokasi kasar lebih baik daripada gagal total.

Yang dilempar adalah **String**, bukan `Exception`. Karena itu di layar ada pola:
```dart
_error = e is String ? e : ApiClient.errorMessage(e);
```
— String langsung ditampilkan, selain itu diterjemahkan oleh `errorMessage`.

### `showSnack()`

```dart
ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? const Color(0xFF8E1B12) : null, behavior: SnackBarBehavior.floating));
```
`hideCurrentSnackBar()` dulu supaya snackbar tidak antre bertumpuk saat tombol ditekan berkali-kali. Operator `..` (cascade) memanggil dua method pada objek yang sama.

---

## 9. `models/user.dart`

### `UserRegion`

Desa tempat tinggal user, bagian dari respons `/v1/me`:
```json
{"user": {"id": 5, "name": "Budi", "region": {"id": 3, "name": "Sobokerto", "risk_score": 72, "risk_status": "TINGGI"}}}
```
```dart
factory UserRegion.fromJson(Map<String, dynamic> j) => UserRegion(
  id: toInt(j['id']),
  name: j['name'].toString(),
  riskScore: toInt(j['risk_score']),
  riskStatus: (j['risk_status'] ?? '').toString().toLowerCase(),
);
```
`riskStatus` di-lowercase agar perbandingan tidak peka huruf besar.

### `AppUser`

```dart
String get initials {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
}
```
Memecah nama berdasarkan spasi (`\s+` menangani spasi ganda), ambil 2 kata pertama, huruf pertama masing-masing. "budi santoso wibowo" → "BS". Dipakai untuk `CircleAvatar` di Profil.

```dart
region: j['region'] is Map ? UserRegion.fromJson(Map<String, dynamic>.from(j['region'])) : null,
```
- Cek `is Map` dulu karena region bisa `null` (akun lama tanpa desa).
- `Map<String, dynamic>.from(...)` diperlukan karena JSON dari Dio bertipe `Map<dynamic, dynamic>`; tanpa konversi, `fromJson` akan error tipe.

---

## 10. `models/region.dart`

### `Region`

Data desa untuk peta dari `GET /public/peta`.

```dart
factory Region.fromJson(Map<String, dynamic> j) {
  final raw = j['boundary'];
  final points = <LatLng>[];
  if (raw is List) {
    for (final p in raw) {
      if (p is List && p.length >= 2) points.add(LatLng(toDouble(p[0]), toDouble(p[1])));
    }
  }
  ...
}
```
- Format `boundary` dari backend: `[[lat, lng], [lat, lng], ...]`. **Bukan GeoJSON** — GeoJSON memakai urutan `[lng, lat]`. Jika suatu hari backend beralih ke GeoJSON, parser ini harus ditukar urutannya.
- Setiap titik diperiksa (`is List && length >= 2`); titik rusak dilewati, bukan membuat seluruh parse gagal.
- `center` diambil dari kolom `latitude`/`longitude` desa.
- `dominantIssue` — masalah yang paling banyak menyumbang skor (dari analisis backend), boleh null.

### `Landmark`

Fasilitas umum (polsek, puskesmas, masjid, sekolah, kantor desa). Field `category` berupa teks bebas, yang kemudian dicocokkan dengan kata kunci di `peta_screen`.

### `MapData`

Wadah sederhana `regions` + `landmarks` agar `MapService.load()` cukup mengembalikan satu objek.

---

## 11. `models/report.dart`

### `ReportStatus`

```dart
static const terkirim = ReportStatus('Terkirim', Color(0xFFE4ECF6), Color(0xFF16396B));
static const diproses = ReportStatus('Diproses', Color(0xFFFDEBDD), Color(0xFF9A3412));
static const selesai  = ReportStatus('Selesai',  Color(0xFFDDF3E6), Color(0xFF14532D));
static const ditolak  = ReportStatus('Ditolak',  Color(0xFFECEEF1), Color(0xFF4B5563));
```
Empat status tampilan, masing-masing dengan label, warna latar, warna teks. Dibuat `const` sehingga bisa dibandingkan dengan `==` (dipakai di `status_laporan_screen`: `status == ReportStatus.ditolak`).

```dart
static ReportStatus from(String? s) {
  switch ((s ?? '').toLowerCase()) {
    case 'assigned': case 'diproses': case 'processing': return diproses;
    case 'resolved': case 'selesai': case 'done':        return selesai;
    case 'rejected': case 'ditolak': case 'palsu':       return ditolak;
    default:                                             return terkirim;
  }
}
```
Backend memakai beberapa istilah (Inggris, Indonesia, dan `palsu` untuk laporan hoaks). Semua dirangkum menjadi 4 status. Status tak dikenal (termasuk `pending`) dianggap **Terkirim** — aman karena itu status paling awal.

### `JenisLaporan`

```dart
static const all = [
  JenisLaporan('Kriminalitas',   'Kriminalitas',  Icons.local_police_outlined),
  JenisLaporan('Kebakaran',      'Kebakaran',     Icons.local_fire_department_outlined),
  JenisLaporan('Bencana alam',   'Bencana',       Icons.flood_outlined),
  JenisLaporan('Fasilitas umum', 'Infrastruktur', Icons.construction_outlined),
];
```
Memisahkan **label UI** dari **nilai backend**. Contoh: user melihat "Fasilitas umum", backend menerima `Infrastruktur`. Mengganti teks UI tidak merusak data.

```dart
static IconData iconFor(String? category) {
  final c = (category ?? '').toLowerCase();
  if (c.contains('krim') || c.contains('ketertiban')) return Icons.local_police_outlined;
  ...
  return Icons.report_outlined;
}
```
Pencocokan **potongan kata** karena laporan dari sumber lain (web admin) bisa memakai kategori sedikit berbeda ("Kriminal", "Ketertiban umum"). Default ikon laporan umum.

### `PublicReport`

Laporan publik untuk "Kejadian terkini" di Beranda.
```dart
regionName: r is Map ? r['name']?.toString() : r?.toString(),
```
Field `region` bisa object (`{"id":3,"name":"Sobokerto"}`) atau string (`"Sobokerto"`) tergantung resource Laravel. Keduanya ditangani.

### `MyReport`

Laporan **milik user** yang disimpan di HP. Ada karena backend **belum menyediakan** endpoint "laporan saya" — laporan dikirim lewat endpoint publik tanpa ikatan ke akun, sehingga aplikasi sendiri yang mengingat kode lacaknya.

- `status` **tidak `final`** supaya bisa diperbarui oleh `refreshMyReports()`.
- `toJson()` / `fromJson()` untuk disimpan sebagai JSON di secure storage.
- `createdAt` di `fromJson` jatuh ke `DateTime.now()` jika rusak, agar tidak crash.

### `JenisSos`

```dart
JenisSos('Kejahatan', 'kriminal',  Icons.local_police),
JenisSos('Kebakaran', 'kebakaran', Icons.local_fire_department),
JenisSos('Medis',     'medis',     Icons.medical_services),
JenisSos('Bencana',   'bencana',   Icons.flood),
```
Sama polanya dengan `JenisLaporan`, tetapi ikonnya varian **terisi** (bukan `_outlined`) karena tampil di latar merah dan perlu lebih tegas.

---

## 12. `services/auth_service.dart`

```dart
final ValueNotifier<AppUser?> user = ValueNotifier(null);
```
**State global user.** `null` = belum masuk. Setiap kali `user.value = ...` diubah, semua `ValueListenableBuilder` yang mendengarkan akan digambar ulang.

### `login(login, password)`

```dart
final res = await _api.dio.post('/v1/login', data: {
  'login': login.trim(),
  'password': password,
  'device_name': 'skkw-mobile',
});
return _saveSession(res.data);
```
- `login` bisa nomor HP **atau** email; backend yang menentukan.
- `trim()` hanya pada login, **tidak** pada password (spasi di password bisa disengaja).
- `device_name` diminta Sanctum untuk menamai token (terlihat di tabel `personal_access_tokens`).

### `register(...)`

```dart
data: {
  'name': name.trim(),
  'phone': phone.trim(),
  if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
  'region_id': regionId,
  'password': password,
  'password_confirmation': password,
  'device_name': 'skkw-mobile',
}
```
- `if (...) 'email': ...` di dalam map literal = **collection if**: key hanya dimasukkan bila kondisinya benar. Email kosong tidak dikirim sama sekali, sehingga validasi `nullable|email` Laravel lolos.
- `password_confirmation` diisi sama dengan password karena aturan Laravel `confirmed`. Pencocokan sebenarnya sudah dilakukan di form (`_confirm`).
- Server langsung mengembalikan token → user otomatis masuk.

### `_saveSession(data)`

```dart
await _api.storage.write(key: 'token', value: data['token'].toString());
final u = AppUser.fromJson(Map<String, dynamic>.from(data['user']));
user.value = u;
return u;
```
Dipakai bersama oleh login & register: simpan token → parse user → umumkan ke seluruh aplikasi.

### `hasToken()` & `me()`

```dart
Future<AppUser?> me() async {
  if (!await hasToken()) return null;
  final res = await _api.dio.get('/v1/me');
  ...
}
```
- Tanpa token → `null` tanpa request (hemat & cepat saat pertama install).
- Dengan token → ambil data terbaru. Dipanggil di Splash (cek sesi) dan saat Beranda ditarik ke bawah (agar skor RSI desa ikut terbaru).

### `logout()`

```dart
try {
  await _api.dio.post('/v1/logout');
} catch (_) {
} finally {
  await _api.storage.delete(key: 'token');
  user.value = null;
}
```
`/v1/logout` mencabut token di server. Jika gagal (offline), error diabaikan dan blok `finally` tetap menghapus token lokal. User **selalu** bisa keluar.

---

## 13. `services/map_service.dart`

```dart
MapData? _cache;

Future<MapData> load({bool refresh = false}) async {
  if (_cache != null && !refresh) return _cache!;
  final res = await ApiClient.instance.dio.get('/public/peta');
  final regions = ((res.data['regions'] ?? []) as List)
      .map((r) => Region.fromJson(Map<String, dynamic>.from(r)))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  final landmarks = ...;
  return _cache = MapData(regions, landmarks);
}
```
- **Cache di memori**: request pertama disimpan di `_cache`. Daftar, Buat Laporan, dan Peta memanggil `load()`, tetapi hanya satu request jaringan yang terjadi.
- `refresh: true` (tombol muat ulang di Peta) memaksa ambil ulang.
- `..sort(...)` — cascade: mengurutkan list lalu mengembalikan list itu sendiri. Desa urut abjad di dropdown.
- `?? []` — aman jika backend tidak mengirim key tersebut.
- `return _cache = ...` — assignment sekaligus return.

---

## 14. `services/report_service.dart`

### `publicReports()`

```dart
final res = await _api.dio.get('/public/laporan');
final data = res.data is Map ? res.data['data'] : res.data;
```
Mendukung dua bentuk respons: dibungkus paginasi/resource Laravel (`{"data": [...]}`) atau array langsung.

### `submit(...)`

```dart
final form = FormData.fromMap({
  'region_id': regionId,
  'title': title,
  'body': body,
  'category': category,
  'reporter_name': ?reporterName,
  'latitude': ?latitude,
  'longitude': ?longitude,
});
```
- **`FormData`** = `multipart/form-data`, format wajib untuk upload file.
- **`'key': ?value`** — fitur Dart 3.8 *null-aware map entry*: jika `value` null, key tidak dimasukkan. Laporan anonim tidak mengirim `reporter_name`; lokasi dimatikan tidak mengirim koordinat.

```dart
for (final p in photos) {
  form.files.add(MapEntry(
    'photos[]',
    MultipartFile.fromBytes(await p.readAsBytes(), filename: p.name),
  ));
}
```
- Nama field `photos[]` (dengan kurung siku) membuat PHP/Laravel membacanya sebagai **array** `$request->file('photos')`.
- `fromBytes` dipakai, bukan `fromFile(path)`, karena di **web tidak ada path file**. Kode yang sama jalan di Android, iOS, dan web.

```dart
final res = await _api.dio.post('/public/laporan', data: form,
    options: Options(sendTimeout: const Duration(seconds: 60)));
```
Batas waktu kirim 60 detik khusus request ini karena upload hingga 5 foto bisa lama di jaringan lambat.

```dart
final code = (res.data['tracking_code'] ?? res.data['code'] ?? '').toString();
await _saveMine(MyReport(code: code, title: title, ...));
return code;
```
Mengambil kode lacak (dua kemungkinan nama key), menyimpannya ke daftar "Laporan Saya" lokal, lalu mengembalikannya untuk ditampilkan di layar Laporan Terkirim.

### `track(code)`

```dart
try {
  final res = await _api.dio.get('/public/laporan/lacak/${Uri.encodeComponent(code.trim())}');
  return Map<String, dynamic>.from(res.data['data']);
} on DioException catch (e) {
  if (e.response?.statusCode == 404) return null;
  rethrow;
}
```
- `Uri.encodeComponent` mengamankan karakter khusus di kode.
- **404 → `null`** (kode tidak ditemukan adalah hasil normal, bukan error). Error lain (`rethrow`) diteruskan ke pemanggil.

### `myReports()`

Membaca JSON `my_reports` dari storage → list `MyReport` → urut terbaru dulu (`b.createdAt.compareTo(a.createdAt)`).

### `refreshMyReports()`

```dart
for (final r in list) {
  try {
    final d = await track(r.code);
    if (d != null && d['status'] != null) r.status = d['status'].toString();
  } catch (_) {/* biarkan status lama bila gagal */}
}
await _writeAll(list);
```
Untuk setiap laporan, tanyakan status terbaru ke server. Jika satu gagal (offline), status lamanya dipakai dan loop tetap lanjut. Hasil akhir disimpan lagi.

### `addByCode(code)`

Melacak sebuah kode; jika ada, tambahkan ke daftar lokal. Dipakai oleh tombol "Lacak dengan ID" — misalnya laporan yang dikirim dari HP lain atau sebelum aplikasi diinstal ulang. Jika tidak ditemukan, melempar String `'Kode laporan tidak ditemukan.'`.

### `_saveMine` & `_writeAll`

```dart
list.removeWhere((e) => e.code == r.code);
list.insert(0, r);
```
Hapus entri dengan kode sama dulu (mencegah duplikat), lalu sisipkan di depan.

---

## 15. `services/sos_service.dart`

### `send(...)`

```dart
final res = await ApiClient.instance.dio.post('/public/sos', data: {
  'category': category,
  'latitude': latitude,
  'longitude': longitude,
  'region_id': ?regionId,
  'reporter_name': ?reporterName,
  'reporter_phone': ?reporterPhone,
  'description': ?description,
});
return (res.data['code'] ?? '').toString();
```
- `latitude`/`longitude` **wajib** — inti dari SOS.
- Data identitas opsional (null-aware entry).
- Dikirim sebagai JSON biasa (bukan multipart), karena tidak ada file.

### `sendSurvey(...)`

`POST /public/survei` dengan 4 skor + komentar opsional. Secara makna tidak berhubungan dengan SOS; hanya ditempatkan di sini karena sama-sama endpoint publik.

---

## 16. `widgets/common.dart`

### `Pill`

```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
    Text(label, ...),
  ]),
)
```
- Radius 999 = bentuk kapsul penuh berapa pun lebarnya.
- `mainAxisSize.min` → lebar mengikuti isi.
- `if (...) ...[a, b]` — collection-if + spread: menyisipkan dua widget sekaligus hanya bila ada ikon.

### `RiskPill` & `StatusPill`

Pembungkus tipis `Pill`: `RiskPill(score: 72)` → pill oranye "Tinggi"; `StatusPill(status: 'assigned')` → pill "Diproses". Layar tidak perlu tahu warna apa yang dipakai.

### `SectionLabel`

```dart
Padding(
  padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
  child: Row(children: [
    Expanded(child: Text(text.toUpperCase(), style: labelSmall abu)),
    ?trailing,
  ]),
)
```
- Judul bagian otomatis KAPITAL, jarak atas 24 / bawah 12 — menyeragamkan ritme vertikal semua layar.
- `?trailing` — *null-aware element*: widget hanya dimasukkan ke `children` jika tidak null. Dipakai di Survei untuk menampilkan nilai slider di kanan judul.

### `ErrorView`

Ikon awan putus + pesan + tombol "Coba lagi" (hanya bila `onRetry` diberikan).

### `EmptyView`

Ikon besar abu muda + judul + subjudul opsional, untuk daftar kosong.

### `IconBox`

```dart
Container(width: size, height: size,
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
  child: Icon(icon, color: fg, size: size * 0.5))
```
Ikon selalu setengah ukuran kotak, sehingga proporsinya sama di ukuran 40 maupun 44.

---

## 17. `widgets/brand.dart`

```dart
Container(
  width: size, height: size,
  decoration: BoxDecoration(color: SkkwColors.amber500, borderRadius: BorderRadius.circular(size * 0.28)),
  child: Icon(Icons.shield_outlined, color: SkkwColors.navy900, size: size * 0.58),
)
```
Logo SKKW digambar dengan kode (tidak ada file gambar). Radius dan ukuran ikon dihitung **proporsional** terhadap `size`, sehingga logo terlihat identik di Splash (72), Login (56), dan Daftar (48).

---

## 18. `screens/splash_screen.dart`

Layar pertama. Tugasnya hanya satu: memutuskan ke mana user diarahkan.

```dart
Future<void> _check() async {
  setState(() => _error = null);
  final auth = AuthService.instance;
  try {
    final u = await auth.me();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(u == null ? '/login' : '/home');
  } on DioException catch (e) {
    if (!mounted) return;
    if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
      Navigator.of(context).pushReplacementNamed('/login');
    } else {
      setState(() => _error = 'Tidak dapat terhubung ke server.');
    }
  }
}
```
| Kondisi | Hasil |
|---|---|
| Belum ada token (`me()` → null) | ke `/login` |
| Token valid | ke `/home` |
| 401/403 (token dicabut / akun nonaktif) | ke `/login` |
| Server tidak terjangkau | tampil pesan + "Coba lagi" + "Ke layar Masuk" |

- `pushReplacementNamed` → Splash dibuang dari stack; tombol back tidak kembali ke Splash.
- `if (!mounted) return;` → setelah `await`, layar bisa saja sudah ditutup. Memakai `context` pada widget yang sudah tidak ada akan error.
- `_error` menentukan UI: `null` → spinner amber; berisi → pesan & tombol.

---

## 19. `screens/login_screen.dart`

### State

```dart
final _form = GlobalKey<FormState>();
final _login = TextEditingController();
final _password = TextEditingController();
bool _loading = false;
bool _obscure = true;
String? _error;
```
- `_form` → untuk memanggil `validate()` pada semua field sekaligus.
- Controller → membaca isi field; wajib di-`dispose()` agar tidak bocor memori.
- `_loading` → menonaktifkan tombol & menampilkan spinner.
- `_obscure` → sembunyikan/tampilkan kata sandi.
- `_error` → pesan error dari server.

### `_submit()`

```dart
if (!_form.currentState!.validate()) return;     // 1. validasi lokal
FocusScope.of(context).unfocus();                // 2. tutup keyboard
setState(() { _loading = true; _error = null; }); // 3. mode memuat
try {
  await AuthService.instance.login(_login.text, _password.text); // 4. panggil API
  if (!mounted) return;
  Navigator.of(context).pushReplacementNamed('/home');          // 5. sukses
} catch (e) {
  setState(() => _error = ApiClient.errorMessage(e));           // 6. gagal
} finally {
  if (mounted) setState(() => _loading = false);                // 7. selesai memuat
}
```

### Tampilan

- **Header navy**: `BrandMark`, judul "Masuk ke SKKW", subjudul putih 72%.
- **Sheet abu** dengan sudut atas radius 24, tinggi minimal 62% layar (`MediaQuery...height * 0.62`) agar tidak terlihat "terpotong" di layar tinggi.
- Field login memakai `keyboardType: emailAddress` dan `autofillHints` email + telepon → pengelola kata sandi HP bisa mengisi otomatis.
- Field password: `onFieldSubmitted: (_) => _submit()` → menekan "Selesai" di keyboard langsung masuk.
- `suffixIcon` IconButton mata, dengan `tooltip` yang berubah sesuai keadaan (aksesibilitas).
- **Kotak error** pola standar proyek: latar `#FDE7E5`, ikon & teks `#8E1B12`, radius 12.
- **Tombol Masuk**: `onPressed: _loading ? null : _submit` → `null` membuat tombol disabled; isi berganti menjadi spinner 22×22.
- "Daftar sekarang" → `Navigator.push(DaftarScreen)`; dinonaktifkan saat memuat.
- **Tombol merah "Telepon 112"** tersedia bahkan sebelum login — keadaan darurat tidak boleh terhalang akun.

---

## 20. `screens/daftar_screen.dart`

### State

Lima controller (nama, HP, email, sandi, ulang sandi), ditambah:
- `_regions` — daftar desa untuk dropdown,
- `_loadError` — gagal memuat desa,
- `_regionId` — desa terpilih,
- `_setuju` — checkbox pernyataan,
- `_loading`, `_error`, `_obscure`.

### `_loadRegions()`

```dart
final data = await MapService.instance.load();
if (mounted) setState(() => _regions = data.regions);
```
Daftar desa diambil dari endpoint peta (sudah berisi semua desa). Jika gagal, dropdown diganti `ErrorView` dengan tombol coba lagi.

### `_normalPhone(v)`

```dart
static String _normalPhone(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  return d.startsWith('62') ? '0${d.substring(2)}' : d;
}
```
- `\D` = semua karakter **bukan digit** → spasi, `+`, `-`, kurung dibuang.
- Awalan `62` diganti `0`.
- Contoh: `+62 812-3456-7890` → `6281234567890` → `081234567890`.

Normalisasi ini **sama dengan yang dilakukan server**, sehingga nomor yang diketik dengan format berbeda tetap dianggap sama dan login dengan HP konsisten.

### Validator setiap field

| Field | Aturan |
|---|---|
| Nama | `trim().length >= 3`, maks 100 (`maxLength`, penghitung disembunyikan dengan `counterText: ''`) |
| HP | Setelah dinormalisasi cocok `^08[0-9]{8,11}$` → total 10–13 digit diawali 08 |
| Email | Boleh kosong; jika diisi cocok `^[^@\s]+@[^@\s]+\.[^@\s]+$` |
| Desa | Wajib dipilih |
| Kata sandi | Minimal 8 karakter |
| Ulang sandi | Harus sama dengan `_password.text` |

### Dropdown desa

```dart
DropdownButtonFormField<int>(
  initialValue: _regionId,
  key: ValueKey('region-${_regions.length}'),
  ...
  hint: Text(_regions.isEmpty ? 'Memuat daftar desa…' : 'Pilih desa'),
)
```
`initialValue` hanya dibaca saat widget dibuat. `key` yang berubah ketika jumlah desa berubah (0 → 20) **memaksa Flutter membuat ulang** dropdown setelah data datang.

### `_submit()`

1. Validasi form.
2. Cek `_setuju`; jika belum dicentang → tampil pesan di kotak error (bukan validator, karena checkbox bukan `FormField`).
3. `AuthService.register(...)` dengan nomor yang sudah dinormalisasi.
4. Sukses → `pushNamedAndRemoveUntil('/home', (_) => false)` → layar Login & Daftar dihapus dari stack; tombol back di Beranda tidak kembali ke form.

Tombol Daftar juga disabled selama `_regions.isEmpty` (desa belum termuat).

`AutofillGroup` membungkus field agar fitur isi otomatis HP mengenali form sebagai satu kesatuan (termasuk menawarkan menyimpan kata sandi baru — `AutofillHints.newPassword`).

---

## 21. `screens/home_shell.dart`

Kerangka utama setelah masuk: konten + navigasi bawah.

```dart
int _index = 0;
final _laporanKey = GlobalKey<StatusLaporanScreenState>();
```

### `_goTo(i)`

```dart
void _goTo(int i) {
  if (i == 2) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const SosKonfirmasiScreen(),
    ));
    return;
  }
  setState(() => _index = i);
  if (i == 3) _laporanKey.currentState?.reload();
}
```
- **Tab SOS (indeks 2) bukan tab sungguhan.** Ia membuka layar penuh. `fullscreenDialog: true` memberi animasi naik dari bawah dan tombol tutup (×), menandakan aksi khusus. `_index` tidak berubah, sehingga setelah SOS ditutup user kembali ke tab sebelumnya.
- **Tab Laporan (indeks 3)** memanggil `reload()` milik `StatusLaporanScreen` melalui `GlobalKey`, sehingga status selalu segar setiap tab dibuka. Untuk itu kelas state-nya sengaja **publik** (`StatusLaporanScreenState`, tanpa garis bawah) agar bisa diakses dari file lain.

### `IndexedStack`

```dart
IndexedStack(index: _index, children: [
  BerandaScreen(onNavigate: _goTo),
  const PetaScreen(),
  const SizedBox.shrink(),   // slot SOS kosong
  StatusLaporanScreen(key: _laporanKey),
  const ProfilScreen(),
])
```
`IndexedStack` menampilkan satu anak, tetapi **semua anak tetap hidup**. Keuntungannya: posisi scroll, peta yang sudah di-zoom, dan data yang sudah dimuat tidak hilang saat pindah tab. Slot ke-2 diisi `SizedBox.shrink()` hanya agar indeks tetap sejajar dengan tombol navigasi.

`BerandaScreen` menerima `_goTo` sebagai callback, sehingga kartu RSI/SOS/pintasan di Beranda bisa mengganti tab.

### Tombol SOS di navigasi

Ikon diganti `Container` kapsul merah 52×36 bertuliskan "SOS", agar menonjol dibanding 4 tab lain. Label di bawahnya "Darurat".

---

## 22. `screens/beranda_screen.dart`

```dart
const kAmbangPeringatan = 65;
```
Ambang peringatan dini (sama dengan level "Tinggi"). Harus disamakan dengan `AiService` di backend. Diekspor dan dipakai juga oleh `NotifikasiScreen`.

### State & muat ulang

```dart
late Future<List<PublicReport>> _reports;

void initState() { _reports = ReportService.instance.publicReports(); }

Future<void> _refresh() async {
  final f = ReportService.instance.publicReports();
  setState(() => _reports = f);
  try {
    await AuthService.instance.me();
    await f;
  } catch (_) {}
}
```
- Future disimpan di state (bukan dibuat di `build`), supaya request tidak terulang setiap kali widget digambar ulang.
- `_refresh` (tarik ke bawah) melakukan dua hal: laporan publik baru **dan** `me()` — yang memperbarui skor RSI desa user di `AuthService.user`, sehingga `_RsiCard` ikut berubah otomatis.
- Error ditelan di sini karena `FutureBuilder` yang akan menampilkan errornya.

### Struktur `build`

```dart
ValueListenableBuilder<AppUser?>(
  valueListenable: AuthService.instance.user,
  builder: (context, user, _) => RefreshIndicator(
    onRefresh: _refresh,
    child: CustomScrollView(slivers: [
      SliverToBoxAdapter(child: _Header(user: user)),
      SliverPadding(..., sliver: SliverList.list(children: [ ... ])),
    ]),
  ),
)
```
- `ValueListenableBuilder` → seluruh beranda digambar ulang saat data user berubah.
- `CustomScrollView` + sliver → header navy ikut menggulir bersama konten.

Urutan isi:
1. `_RsiCard` — hanya bila user punya desa.
2. `_WarningBanner` — hanya bila skor ≥ 65.
3. `_SosCard`.
4. `SectionLabel('Pintasan')` + 4 `_Shortcut`.
5. `SectionLabel('Kejadian terkini')` + `FutureBuilder`:
   - belum selesai → spinner,
   - error → `ErrorView`,
   - kosong → `EmptyView`,
   - ada data → `Card` berisi maksimal **8** `_ReportTile` dengan `Divider` di antaranya (`if (i > 0)` agar tidak ada garis di atas item pertama).

### Widget privat

| Widget | Isi |
|---|---|
| `_Header` | Latar navy; padding atas `MediaQuery.padding.top + 16` agar tidak tertutup status bar. "Halo," + nama + "Desa X" (ikon pin amber) + tombol notifikasi |
| `_RsiCard` | Label "INDEKS RISIKO DESA (RSI)" + `RiskPill`; angka skor besar (40) berwarna risiko + "/100"; `LinearProgressIndicator(value: score / 100)`; tautan "Lihat di peta risiko". Seluruh kartu bisa diketuk → tab Peta |
| `_WarningBanner` | Latar amber100, border amber500; level "KRITIS" (≥85) atau "TINGGI"; kalimat ajakan waspada |
| `_SosCard` | `Material` merah + `InkWell` (efek riak); lingkaran "SOS" + teks "Butuh bantuan darurat?" → membuka SOS lewat `onNavigate(2)` |
| `_Shortcut` | `Expanded` + `Card` + `IconBox` + label 2 baris. Empat buah: Buat Laporan (push), Peta (tab 1), Status (tab 3), Telepon 112 |
| `_ReportTile` | `ListTile`: ikon jenis, judul 1 baris, "Desa · 5 menit lalu", `StatusPill` |

---

## 23. `screens/peta_screen.dart`

### State

```dart
final _map = MapController();       // mengendalikan posisi/zoom peta dari kode
late Future<MapData> _data;
bool _showLandmarks = true;
static const _ngemplak = LatLng(-7.549, 110.852);  // pusat Kec. Ngemplak
```

### Fungsi

| Fungsi | Kerja |
|---|---|
| `_reload()` | `MapService.load(refresh: true)` — abaikan cache |
| `_myLocation()` | `ambilLokasi()` → `_map.move(posisi, 15)`; gagal → snackbar merah |
| `_openRegion(r)` | Geser ke pusat desa (zoom 14) lalu buka `_RegionSheet` di bottom sheet |
| `_showLandmark(l)` | Bottom sheet: ikon, nama, kategori, deskripsi, tombol "Petunjuk arah" |

### Lapisan peta (urutan = tumpukan dari bawah)

```dart
FlutterMap(
  mapController: _map,
  options: const MapOptions(initialCenter: _ngemplak, initialZoom: 13, minZoom: 10, maxZoom: 18),
  children: [
    TileLayer(...),        // 1. peta dasar OSM
    PolygonLayer(...),     // 2. wilayah desa berwarna
    if (_showLandmarks) MarkerLayer(...),  // 3. fasilitas
    MarkerLayer(...),      // 4. label desa
    RichAttributionWidget(...),  // 5. atribusi
  ],
)
```

**PolygonLayer:**
```dart
for (final r in data.regions.where((r) => r.boundary.length >= 3))
  Polygon(
    points: r.boundary,
    color: SkkwColors.riskColor(r.riskScore).withValues(alpha: 0.32),
    borderColor: r.id == myRegionId ? SkkwColors.navy900 : Colors.white,
    borderStrokeWidth: r.id == myRegionId ? 3 : 2,
  ),
```
- Hanya desa dengan ≥3 titik (poligon minimum) yang digambar.
- Isi warna risiko transparan 32% agar jalan di bawahnya tetap terlihat.
- **Desa user diberi garis navy tebal** agar mudah dikenali.

**Label desa** — marker 120×34 berisi `_RegionLabel` ("Nama · skor" dengan border warna risiko). Diketuk → `_openRegion`.

**Atribusi** "© OpenStreetMap contributors" wajib menurut lisensi OSM.

### Overlay di atas peta

`Stack` berisi:
- `_Legend` di kiri atas — skala warna RSI 4 tingkat.
- Dua `FloatingActionButton.small` di kanan bawah: kembali ke Ngemplak (zoom 13) dan lokasi saya. Masing-masing punya `heroTag` unik — tanpa ini, beberapa FAB dalam satu pohon `IndexedStack` menimbulkan error "multiple heroes".

### `_LandmarkIcon.style(category)`

```dart
if (s.contains('polisi') || s.contains('polsek') || s.contains('pos')) return (Icons.local_police, navy700);
if (s.contains('damkar') || s.contains('pemadam')) return (Icons.fire_truck, riskTinggi);
if (s.contains('rumah sakit') || 'puskesmas' || 'klinik' || 'kesehatan') return (Icons.local_hospital, sos);
if (s.contains('sekolah')) return (Icons.school, navy500);
if (s.contains('ibadah') || s.contains('masjid')) return (Icons.mosque, riskAman);
if (s.contains('kantor') || 'desa' || 'kecamatan') return (Icons.account_balance, navy900);
return (Icons.place, inkMuted);
```
Kategori fasilitas berupa teks bebas, jadi dipetakan dengan kata kunci ke pasangan (ikon, warna). Hasilnya lingkaran putih dengan border & ikon berwarna.

### `_RegionSheet`

Isi bottom sheet desa: nama + `RiskPill`, skor besar, progress bar, kotak "FAKTOR DOMINAN" (atau "Belum ada data"), tombol "Petunjuk arah ke desa".

---

## 24. `screens/buat_laporan_screen.dart`

Layar paling kompleks di aplikasi.

### State

```dart
final _form = GlobalKey<FormState>();
final _title = TextEditingController();
final _body = TextEditingController();
static const _urgensi = ['Darurat', 'Segera', 'Normal'];

List<Region> _regions = [];
String? _loadError;
JenisLaporan? _jenis;          // belum dipilih = null
String _urgency = 'Normal';
int? _regionId;
bool _anonim = false;
bool _pakaiLokasi = true;
double? _lat, _lng;
bool _locating = false;
bool _sending = false;

static const _maxFoto = 5;
static const _maxBytes = 4 * 1024 * 1024;   // 4 MB
final _picker = ImagePicker();
final List<({XFile file, Uint8List bytes})> _photos = [];
```
- Batas foto **mengikuti validasi backend** (`photos max:5`, `photos.* max:4096` KB). Memeriksa di aplikasi lebih dulu menghindari upload panjang yang akhirnya ditolak server.
- `_photos` berisi **record bernama** `({XFile file, Uint8List bytes})`: `file` untuk dikirim, `bytes` untuk thumbnail (`Image.memory`) tanpa membaca ulang file.

### `initState`

```dart
_loadRegions();
_getLocation();
```
Keduanya berjalan **bersamaan** (tidak di-`await` satu per satu). GPS sudah mulai dicari selagi user mengisi form, sehingga saat menekan Kirim koordinat biasanya sudah siap.

### `_loadRegions()`

```dart
setState(() {
  _regions = data.regions;
  _regionId ??= AuthService.instance.user.value?.region?.id;
  if (!_regions.any((r) => r.id == _regionId)) _regionId = null;
});
```
- `??=` → isi dengan desa user **hanya jika** belum dipilih.
- Jika desa user tidak ada di daftar (data tidak sinkron), dikosongkan agar dropdown tidak error karena nilai yang tidak tersedia di `items`.

### `_getLocation()`

Mengatur `_locating` (untuk teks "Mengambil lokasi…"), memanggil `ambilLokasi()`, menyimpan `_lat`/`_lng`. Gagal → snackbar; user tetap bisa mengirim tanpa lokasi.

### `_pilihSumberFoto()`

```dart
final source = await showModalBottomSheet<ImageSource>(..., builder: (ctx) => ...
  ListTile(..., onTap: () => Navigator.pop(ctx, ImageSource.camera)),
  ListTile(..., onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
);
if (source != null) await _ambilFoto(source);
```
Bottom sheet **mengembalikan nilai** lewat `Navigator.pop(ctx, nilai)`. Ditutup tanpa memilih → `null` → tidak melakukan apa-apa.

### `_ambilFoto(source)`

```dart
final sisa = _maxFoto - _photos.length;
if (sisa <= 0) return;

final List<XFile> files;
if (source == ImageSource.gallery && sisa > 1) {
  files = await _picker.pickMultiImage(limit: sisa, maxWidth: 1920, maxHeight: 1920, imageQuality: 80);
} else {
  final f = await _picker.pickImage(source: source, maxWidth: 1920, maxHeight: 1920, imageQuality: 80);
  files = [?f];
}
```
- Galeri dengan sisa slot >1 → pilih **banyak foto** sekaligus, dibatasi `limit: sisa`.
- Kamera (atau sisa 1) → satu foto.
- `maxWidth/maxHeight 1920` + `imageQuality 80` → foto HP 12 MB biasanya menjadi ±300–800 KB. Upload ringan dan hampir selalu di bawah 4 MB.
- `[?f]` → *null-aware element*: jika user membatalkan (`f == null`) list menjadi kosong.

```dart
for (final f in files.take(sisa)) {
  final bytes = await f.readAsBytes();
  if (bytes.length > _maxBytes) terlaluBesar++;
  else baru.add((file: f, bytes: bytes));
}
setState(() => _photos.addAll(baru));
```
Setiap foto dicek ukurannya; yang lebih dari 4 MB dilewati dan dihitung. Lalu snackbar memberi tahu jumlah yang dilewati, atau bahwa batas 5 foto tercapai. Exception (misal izin kamera ditolak) → pesan "Periksa izin kamera/galeri".

### `_submit()`

```dart
if (_jenis == null) { showSnack(... 'Pilih jenis kejadian terlebih dahulu.'); return; }
if (!_form.currentState!.validate()) return;
FocusScope.of(context).unfocus();

final region = _regions.firstWhere((r) => r.id == _regionId);
final user = AuthService.instance.user.value;
final body = '[Urgensi: $_urgency] ${_body.text.trim()}';
```
- Jenis kejadian dicek manual karena `_SelectTile` bukan `FormField`.
- **Urgensi disisipkan ke awal kronologi** karena backend belum punya kolom urgensi. Petugas di panel admin tetap bisa membacanya.

```dart
final code = await ReportService.instance.submit(
  regionId: region.id,
  regionName: region.name,
  title: _title.text.trim(),
  body: body.length > 2000 ? body.substring(0, 2000) : body,
  category: _jenis!.value,
  reporterName: _anonim ? null : user?.name,
  latitude: _pakaiLokasi ? _lat : null,
  longitude: _pakaiLokasi ? _lng : null,
  photos: [for (final p in _photos) p.file],
);
```
- `body` dipotong 2000 karakter (batas backend). Field kronologi dibatasi 1950 agar ada ruang untuk awalan urgensi.
- **Anonim** → nama tidak dikirim. **Lokasi dimatikan** → koordinat tidak dikirim.
- `[for (final p in _photos) p.file]` → *collection for*: mengambil hanya `XFile` dari setiap record.

```dart
Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => LaporanTerkirimScreen(...)));
```
`pushReplacement` → form dibuang dari stack. Tombol back/"Kembali" di layar sukses langsung ke layar asal, bukan ke form yang sudah terkirim (mencegah kirim ganda).

### Susunan form

1. **Jenis kejadian** — `GridView.count` 2 kolom berisi 4 `_SelectTile`. `shrinkWrap: true` + `NeverScrollableScrollPhysics` agar grid tidak punya scroll sendiri di dalam `ListView`.
2. **Tingkat urgensi** — 3 `ChoiceChip`.
3. **Detail laporan** — Judul (5–150 karakter), Kronologi (10–1950, 4–8 baris), dropdown desa. `key: ValueKey('region-${_regions.length}-$_regionId')` membuat dropdown dibangun ulang saat daftar desa atau nilai awal berubah.
4. **Foto bukti** — `SectionLabel` menampilkan hitungan `(2/5)`; `ListView` horizontal berisi `_FotoThumb` + `_TambahFotoTile` (hilang bila sudah 5). Saat mengirim, tombol hapus & tambah dinonaktifkan (`onTap: _sending ? null : ...`).
5. **Lokasi & identitas** — `Card` berisi `SwitchListTile` GPS (subjudul: "Mengambil lokasi…" / "Lokasi belum didapat" / koordinat 6 desimal font mono) + tombol "Ambil ulang lokasi" bila gagal; `SwitchListTile` anonim.
6. **Tombol Kirim Laporan** — disabled saat mengirim atau desa belum termuat.
7. Catatan: untuk keadaan mengancam nyawa gunakan SOS/112.

### Widget privat

| Widget | Kerja |
|---|---|
| `_SelectTile` | Tile pilihan: terpilih → latar navy100, border navy700 1.5, ikon & teks navy; tidak → putih, border line |
| `_FotoThumb` | Gambar 96×96 radius 14. `cacheWidth: 288` → gambar didekode pada resolusi kecil (3× ukuran tampil) agar hemat memori. Tombol × lingkaran hitam transparan di pojok |
| `_TambahFotoTile` | Kotak 96×96 border line, ikon kamera + "Tambah foto" |

---

## 25. `screens/laporan_terkirim_screen.dart`

`StatelessWidget` — hanya menampilkan data yang diberikan lewat konstruktor (`code`, `title`, `jenis`, `regionName`, `urgency`).

```dart
String get _estimasi => switch (urgency) {
  'Darurat' => '± 15 menit',
  'Segera'  => '± 1 jam',
  _         => '1×24 jam',
};
```
*Switch expression* Dart 3 — `_` adalah kasus lainnya.

```dart
Widget row(String k, String v) => Padding(...Row([SizedBox(width: 110, child: Text(k)), Expanded(child: Text(v))]));
```
Fungsi lokal di dalam `build` untuk membuat baris "kunci : nilai" dengan kolom kunci selebar 110 agar rata.

Isi:
- Lingkaran hijau dengan centang.
- "Laporan terkirim" + ucapan terima kasih.
- Kartu **ID LAPORAN**: `SelectableText` font mono 20 (bisa diblok & disalin manual) + tombol salin (`Clipboard.setData`) → snackbar "ID laporan disalin".
- Ringkasan: Judul, Jenis, Desa, Urgensi, Estimasi respons.
- Tombol Kembali → `pop()`.

---

## 26. `screens/status_laporan_screen.dart`

### `reload()` (publik, dipanggil dari `HomeShell`)

```dart
final local = await ReportService.instance.myReports();
setState(() { _items = local; _loading = local.isEmpty; });

final fresh = await ReportService.instance.refreshMyReports();
setState(() { _items = fresh; _loading = false; });
```
**Dua tahap:**
1. Data **lokal** langsung tampil (instan, tanpa jaringan). Spinner hanya muncul bila memang belum ada data.
2. Status **terbaru dari server** menyusul dan menggantikan data.

User tidak pernah melihat layar kosong menunggu jaringan.

### `_filter(tab)`

```dart
tab == 'Semua' ? _items : _items.where((r) => ReportStatus.from(r.status).label == tab).toList();
```
Menyaring berdasarkan label tampilan. Laporan "Ditolak" hanya muncul di tab "Semua".

### `_lacak()`

1. `showDialog<String>` dengan `TextField` (huruf kapital otomatis, font mono). "Lacak" → `pop(ctx, teks)`, "Batal" → `pop(ctx)` (null).
2. `ReportService.addByCode(code)`.
3. `reload()` + snackbar sukses. Gagal → snackbar error (String langsung, atau `errorMessage`).

### `_buat()`

```dart
await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BuatLaporanScreen()));
reload();
```
`await push` menunggu sampai layar yang dibuka ditutup, lalu daftar dimuat ulang agar laporan baru langsung tampil.

### Tampilan

- `DefaultTabController` + `TabBar` di bagian bawah AppBar. Label tab menyertakan jumlah: "Diproses (2)". `isScrollable` + `TabAlignment.start` agar tab rata kiri dan bisa digeser bila sempit.
- `FloatingActionButton.extended` "Buat laporan".
- `TabBarView` → setiap tab adalah `RefreshIndicator` + `_List`.

### `_List`

Kosong → `EmptyView` **di dalam `ListView`**. Ini disengaja: `RefreshIndicator` hanya bekerja pada widget yang bisa digulir, jadi tarik-untuk-muat-ulang tetap berfungsi walau daftar kosong. Padding bawah 96 agar kartu terakhir tidak tertutup FAB.

### `_ReportCard`

```dart
final status = ReportStatus.from(r.status);
final step = switch (status.label) { 'Diproses' => 1, 'Selesai' => 2, _ => 0 };
final rejected = status == ReportStatus.ditolak;
```
Isi: `IconBox` jenis, kode lacak (mono abu), judul (2 baris), `StatusPill`, baris "Kategori · Desa · tanggal", lalu `_Timeline(step)` — atau teks penolakan jika ditolak.

### `_Timeline`

Tiga titik (Terkirim → Diproses → Selesai) dihubungkan garis.
- Titik `i <= step` → lingkaran navy terisi dengan centang.
- Garis `i < step` → navy; selebihnya abu.
- Garis diberi `margin bottom: 18` agar sejajar dengan tengah lingkaran, bukan dengan teks label di bawahnya.

---

## 27. `screens/sos_konfirmasi_screen.dart`

Layar sebelum SOS terkirim, dirancang untuk **mencegah salah tekan** tanpa memperlambat keadaan darurat.

### Mesin status

```dart
enum _Phase { countdown, sending, failed }
```
```
countdown ──(3 dtk habis / "Kirim sekarang")──► sending ──sukses──► SosAktifScreen
    ▲                                              │
    └──── ganti jenis (ulang 3 dtk)                └──gagal──► failed ──"Coba kirim lagi"──► sending
```

### `_start()`

```dart
_timer?.cancel();
setState(() { _left = _total; _phase = _Phase.countdown; _error = null; });
HapticFeedback.heavyImpact();
_timer = Timer.periodic(const Duration(seconds: 1), (t) {
  if (_left <= 1) {
    t.cancel();
    _send();
  } else {
    HapticFeedback.mediumImpact();
    setState(() => _left--);
  }
});
```
- Timer lama dibatalkan dulu (aman dipanggil berulang).
- Getaran kuat saat mulai, getaran sedang setiap detik — umpan balik walau user tidak melihat layar.
- Saat hitungan mencapai 1 dan detik berikutnya tiba → kirim otomatis.

### `_pick(jenis)`

```dart
setState(() => _jenis = j);
if (_phase == _Phase.countdown) _start();
```
Mengganti jenis darurat **mengulang hitungan 3 detik**, supaya SOS tidak terkirim dengan jenis yang salah tepat saat user sedang memilih.

### `_send()`

```dart
_timer?.cancel();
setState(() => _phase = _Phase.sending);
try {
  final pos = await ambilLokasi();
  final user = AuthService.instance.user.value;
  final code = await SosService.instance.send(
    category: _jenis.value,
    latitude: pos.latitude, longitude: pos.longitude,
    regionId: user?.region?.id,
    reporterName: user?.name,
    reporterPhone: user?.phone,
    description: 'SOS ${_jenis.label} dari aplikasi SKKW',
  );
  Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SosAktifScreen(...)));
} catch (e) {
  setState(() { _phase = _Phase.failed; _error = e is String ? e : ApiClient.errorMessage(e); });
}
```
GPS diambil **saat itu juga** (bukan cache) agar lokasi akurat. Nomor HP user ikut dikirim supaya petugas bisa menelepon balik. `pushReplacement` → layar konfirmasi dibuang; back dari SOS Aktif tidak kembali ke hitung mundur.

### `dispose()`

`_timer?.cancel()` — wajib. Jika user menekan Batalkan, timer yang masih jalan bisa memanggil `_send()` setelah layar ditutup.

### Tampilan

- Latar merah penuh.
- `_Dial` di tengah, isinya bergantung fase:
  - `countdown` → angka besar (88) + "detik", ditambah cincin progres beranimasi,
  - `sending` → spinner + "Mengambil lokasi & mengirim…",
  - `failed` → ikon error.
- Kotak putih "Gagal mengirim: …" bila gagal.
- 4 `_TypeButton` jenis darurat (disabled saat mengirim).
- Tombol putih "Kirim sekarang" (fase countdown) atau "Coba kirim lagi" (fase failed); tidak ada tombol saat sending.
- "Batalkan" (disabled saat mengirim) dan "112".

### `_Dial` — animasi cincin

```dart
TweenAnimationBuilder<double>(
  key: ValueKey(left),
  tween: Tween(begin: left / total, end: (left - 1) / total),
  duration: const Duration(seconds: 1),
  builder: (_, v, _) => CircularProgressIndicator(value: v, ...),
)
```
Setiap detik cincin berkurang mulus sepertiga (3/3 → 2/3 → 1/3 → 0). `key: ValueKey(left)` membuat animasi **dimulai ulang** setiap kali `left` berubah; tanpa key, Flutter akan menganggapnya widget yang sama dan tidak memutar ulang tween.

---

## 28. `screens/sos_aktif_screen.dart`

Menampilkan bahwa SOS sedang berlangsung.

### Stopwatch

```dart
_timer = Timer.periodic(const Duration(seconds: 1), (_) {
  setState(() => _elapsed = DateTime.now().difference(widget.sentAt));
});

String get _clock {
  final m = _elapsed.inMinutes.toString().padLeft(2, '0');
  final s = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
```
Waktu dihitung dari selisih `now - sentAt` (bukan menambah 1 tiap tick), sehingga tetap akurat walau timer sempat tertunda. Ditampilkan font mono 48 → `03:27`.

### Mencegah tertutup tidak sengaja

```dart
PopScope(
  canPop: false,
  onPopInvokedWithResult: (didPop, _) { if (!didPop) _selesai(); },
  ...
)
```
Tombol/gestur back sistem **diblokir**, dan sebagai gantinya muncul dialog `_selesai()`: "Tutup layar SOS? Sinyal tetap tercatat…". Hanya bila user memilih "Tutup" layar ditutup.

### Isi

- Header merah: pill "● SOS AKTIF", stopwatch, jenis + kode SOS.
- Kartu lokasi terkirim (koordinat mono) + tombol buka di Google Maps.
- Kartu **RESPONS PETUGAS** — 3 `_Step`:
  ```dart
  ('Sinyal SOS terkirim', ..., true),
  ('Diteruskan ke petugas', 'Admin ${kebakaran/bencana ? 'Damkar' : 'Polsek'} menerima notifikasi', true),
  ('Petugas menuju lokasi', 'Status diperbarui oleh petugas', false),
  ```
  Instansi tujuan dipilih dari jenis SOS. Ini **record list** `(String, String, bool)`, diakses dengan `.$1`, `.$2`, `.$3`. Status langkah saat ini masih tetap di kode, belum diambil dari server.
- Kotak amber berisi arahan keselamatan.
- Tombol merah "Telepon 112" dan "Tutup layar SOS".

### `_Step`

`IntrinsicHeight` + `Row`: kolom kiri berisi lingkaran (hijau dengan centang bila selesai, spinner kecil bila belum) dan garis vertikal yang memanjang setinggi teks (`Expanded` di dalam `Column`). `IntrinsicHeight` diperlukan agar garis tahu tinggi barisnya.

---

## 29. `screens/notifikasi_screen.dart`

Backend belum punya `GET /api/v1/notifikasi`, jadi isi layar **disusun dari data yang sudah ada**.

```dart
_reports = ReportService.instance.refreshMyReports();
...
final region = AuthService.instance.user.value?.region;
final warn = region != null && region.riskScore >= kAmbangPeringatan;
```

### Bagian "Peringatan dini"

- `warn == true` → kartu amber: "Risiko Tinggi/Kritis di Desa X" + `RiskPill`, "Skor RSI 72/100 melewati ambang peringatan (65)", lalu **SARAN TINDAKAN** — 4 butir dari konstanta `_saran` (kunci kendaraan, ronda, laporkan hal mencurigakan, simpan nomor 112).
- Selain itu → kartu "Tidak ada peringatan aktif" dengan ikon perisai hijau; subjudul menyebut kondisi desa, atau "Akun belum terhubung ke desa".

### Bagian "Update laporan"

`FutureBuilder` atas `refreshMyReports()`: spinner → kosong (`EmptyView`) → daftar `ListTile` (ikon jenis, judul, "Status: Diproses · 2 jam lalu", `StatusPill`).

Perhatikan `snap.data ?? const <MyReport>[]` — bagian peringatan tetap digambar walau laporan belum selesai dimuat.

---

## 30. `screens/profil_screen.dart`

### Lifecycle observer

```dart
class _ProfilScreenState extends State<ProfilScreen> with WidgetsBindingObserver {
  void initState() { WidgetsBinding.instance.addObserver(this); _loadPrefs(); }
  void dispose()   { WidgetsBinding.instance.removeObserver(this); ... }

  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkLocation();
  }
```
Mixin `WidgetsBindingObserver` memberi tahu saat aplikasi berpindah latar depan/belakang. Kegunaannya: user membuka **Pengaturan HP** untuk mengubah izin lokasi, lalu kembali ke aplikasi → `resumed` → status switch "Akses lokasi" diperbarui sesuai izin sebenarnya.

### Fungsi

| Fungsi | Kerja |
|---|---|
| `_loadPrefs()` | Baca `pref_notif` dari storage (default `true` — hanya `'false'` yang mematikan), lalu cek izin lokasi |
| `_checkLocation()` | Switch lokasi aktif jika izin `always` atau `whileInUse` |
| `_toggleLokasi(v)` | Menyalakan → minta izin; jika ditolak permanen, buka pengaturan aplikasi. Mematikan → **harus** lewat pengaturan sistem (aplikasi tidak bisa mencabut izinnya sendiri) |
| `_logout()` | Dialog konfirmasi → `AuthService.logout()` → `pushNamedAndRemoveUntil('/login')` dengan `rootNavigator: true` agar seluruh stack dibersihkan |

### Tampilan

- Kartu identitas: `CircleAvatar` navy berisi `user.initials`, nama, pill "Warga terverifikasi".
- **Data akun**: `_InfoTile` Nomor HP, Email, Desa (+ `RiskPill`).
- **Pengaturan**: switch notifikasi (disimpan ke storage; saat ini preferensi lokal saja), switch akses lokasi.
- **Lainnya**: Survei kepuasan (push `SurveiScreen`), Tentang aplikasi (`showAboutDialog` termasuk URL server — berguna saat debugging koneksi).
- Tombol merah **Keluar**.

Dibungkus `ValueListenableBuilder` — saat logout `user` menjadi null, sehingga isi diganti `SizedBox.shrink()` dan tidak crash membaca `user.name` sebelum pindah layar.

---

## 31. `screens/survei_screen.dart`

```dart
final _scores = <String, double>{
  'Rasa aman di lingkungan': 70,
  'Kecepatan respons petugas': 70,
  'Sikap & kinerja petugas': 70,
  'Keterbukaan informasi': 70,
};
```
Map literal di Dart **menjaga urutan penyisipan**, sehingga urutan di layar = urutan dikirim.

```dart
for (final k in _scores.keys) ...[
  SectionLabel(k, trailing: Text('${_scores[k]!.round()}')),
  Card(child: Slider(value: _scores[k]!, min: 0, max: 100, divisions: 20, onChanged: (v) => setState(() => _scores[k] = v))),
],
```
Satu `SectionLabel` (dengan nilai di kanan) + satu `Slider` per pertanyaan. `divisions: 20` → slider melompat tiap 5 poin.

### `_submit()`

```dart
if (user?.region == null) { showSnack(... 'Akun belum terhubung ke desa.'); return; }
final v = _scores.values.map((e) => e.round()).toList();
await SosService.instance.sendSurvey(
  regionId: user!.region!.id, name: user.name,
  keamanan: v[0], respon: v[1], petugas: v[2], transparansi: v[3],
  comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
);
showSnack(context, 'Terima kasih, survei terkirim.');
Navigator.of(context).pop();
```
Survei terikat pada desa user. Skor diambil berdasarkan **posisi** (`v[0]`…`v[3]`), sehingga urutan kunci map menentukan kolom backend.

---

## 32. `test/widget_test.dart`

Tiga unit test untuk logika yang paling rawan salah:

```dart
test('Skala RSI', () {
  expect(SkkwColors.riskLabel(10), 'Aman');
  expect(SkkwColors.riskLabel(40), 'Sedang');
  expect(SkkwColors.riskLabel(65), 'Tinggi');
  expect(SkkwColors.riskLabel(85), 'Kritis');
});
```
Menguji tepat di **batas ambang** (40, 65, 85) — tempat bug `>` vs `>=` biasanya terjadi.

```dart
test('Region.fromJson: boundary [lat, lng] & angka berbentuk string', () { ... });
```
Memastikan parser menangani data campuran (angka & string), urutan `[lat, lng]`, dan lowercase `risk_status`.

```dart
test('Status laporan backend → label', () {
  expect(ReportStatus.from('pending').label, 'Terkirim');
  expect(ReportStatus.from('assigned').label, 'Diproses');
  expect(ReportStatus.from('resolved').label, 'Selesai');
});
```

Jalankan dengan `flutter test`.

---

## 33. Ringkasan endpoint & penyimpanan lokal

### Endpoint API

| Method | Endpoint | Auth | Service | Dipanggil dari layar |
|---|---|---|---|---|
| POST | `/v1/login` | – | `AuthService.login` | Login |
| POST | `/v1/register` | – | `AuthService.register` | Daftar |
| GET | `/v1/me` | Bearer | `AuthService.me` | Splash, Beranda (refresh) |
| POST | `/v1/logout` | Bearer | `AuthService.logout` | Profil |
| GET | `/public/peta` | – | `MapService.load` | Peta, Daftar, Buat Laporan |
| GET | `/public/laporan` | – | `ReportService.publicReports` | Beranda |
| POST | `/public/laporan` (multipart) | – | `ReportService.submit` | Buat Laporan |
| GET | `/public/laporan/lacak/{code}` | – | `ReportService.track` | Status Laporan, Notifikasi |
| POST | `/public/sos` | – | `SosService.send` | SOS Konfirmasi |
| POST | `/public/survei` | – | `SosService.sendSurvey` | Survei |

Header `Authorization` sebenarnya dikirim ke **semua** request jika token ada (oleh interceptor); endpoint publik hanya tidak mewajibkannya.

### Penyimpanan lokal (`flutter_secure_storage`)

| Key | Isi | Ditulis oleh | Dibaca oleh |
|---|---|---|---|
| `token` | Bearer token Sanctum | `AuthService._saveSession` | Interceptor `ApiClient`, `AuthService.hasToken` |
| `my_reports` | JSON array `MyReport` | `ReportService._writeAll` | `ReportService.myReports` |
| `pref_notif` | `"true"` / `"false"` | `ProfilScreen` | `ProfilScreen._loadPrefs` |

---

## 34. Pola kode yang berulang

### a. Pemeriksaan `mounted` setelah `await`

```dart
final x = await sesuatu();
if (!mounted) return;
setState(...);  // atau Navigator.of(context)...
```
Selama menunggu, user bisa menutup layar. Memakai `setState`/`context` pada widget yang sudah dilepas akan error.

### b. Tombol dengan status memuat

```dart
ElevatedButton(
  onPressed: _loading ? null : _submit,
  child: _loading
      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
      : const Text('Kirim'),
)
```
`onPressed: null` menonaktifkan tombol sehingga tidak bisa ditekan dua kali.

### c. `try / catch / finally` di setiap aksi

```dart
setState(() => _loading = true);
try { ... sukses ... }
catch (e) { tampilkan ApiClient.errorMessage(e) }
finally { if (mounted) setState(() => _loading = false); }
```
`finally` menjamin status memuat selalu dikembalikan, sukses maupun gagal.

### d. Error berupa String vs Exception

```dart
e is String ? e : ApiClient.errorMessage(e)
```
`ambilLokasi()` dan `addByCode()` melempar String siap tampil; error jaringan diterjemahkan oleh `errorMessage`.

### e. `push` vs `pushReplacement` vs `pushNamedAndRemoveUntil`

| Method | Dipakai saat | Contoh |
|---|---|---|
| `push` | Layar baru di atas, back kembali | Beranda → Buat Laporan |
| `pushReplacement` | Ganti layar sekarang, back tidak kembali ke sini | Form → Laporan Terkirim; SOS Konfirmasi → SOS Aktif |
| `pushNamedAndRemoveUntil(..., (_) => false)` | Hapus seluruh riwayat | Daftar → Home; Logout → Login; 401 → Login |

### f. Future disimpan di state

```dart
late Future<X> _data;
void initState() { _data = service.load(); }
FutureBuilder(future: _data, ...)
```
Bukan `FutureBuilder(future: service.load())` di dalam `build` — itu akan mengulang request setiap kali widget digambar ulang.

### g. Fitur Dart 3 yang dipakai

| Fitur | Contoh | Di mana |
|---|---|---|
| Record | `(Color, Color)`, `({XFile file, Uint8List bytes})` | `theme`, `buat_laporan`, `sos_aktif` |
| Destructuring | `final (bg, fg) = riskPill(score);` | `common`, `peta` |
| Switch expression | `switch (urgency) { 'Darurat' => ..., _ => ... }` | `laporan_terkirim`, `status_laporan`, `sos_konfirmasi` |
| Null-aware map entry | `'reporter_name': ?reporterName` | `report_service`, `sos_service` |
| Null-aware element | `[?f]`, `?trailing` | `buat_laporan`, `common` |
| Wildcard `_` ganda | `(_, _) =>`, `(_, v, _) =>` | `status_laporan`, `sos_konfirmasi` |

---

## 35. Catatan & saran perbaikan

### Fitur yang masih sementara (menunggu backend)

1. **"Laporan Saya" tersimpan lokal.** Hilang jika aplikasi dihapus atau ganti HP. Butuh endpoint `GET /v1/laporan-saya` dan laporan yang terikat ke `user_id`.
2. **Urgensi disisipkan di teks kronologi.** Butuh kolom `urgency` di tabel laporan.
3. **Notifikasi disusun di klien.** Butuh `GET /v1/notifikasi` dan push notification (FCM); switch notifikasi di Profil belum berpengaruh apa-apa.
4. **Langkah respons di SOS Aktif statis.** Butuh endpoint status SOS (`GET /public/sos/{code}`) yang di-polling.

### Potensi bug / perbaikan kode

5. **`refreshMyReports()` berurutan** — N laporan = N request satu per satu. Gunakan `Future.wait` agar paralel, atau endpoint batch.
6. **`splash_screen.dart` hanya menangkap `DioException`.** Error lain (misal secure storage rusak setelah restore backup Android) tidak tertangkap → spinner berputar selamanya. Tambahkan `catch (_)` umum.
7. **`login_screen.dart` baris 42** memanggil `setState` di `catch` tanpa memeriksa `mounted`, berbeda dengan layar lain.
8. **Cache `MapService` tidak kedaluwarsa** kecuali tombol muat ulang di Peta ditekan. Skor RSI pada label peta bisa usang dalam sesi panjang.
9. **Warna mentah** masih ada (`Color(0xFF7C4A03)`, `Color(0xFF8E1B12)`, `Color(0xFFDDF3E6)`, `Color(0xFF4B5563)`) di beberapa layar dan `utils.dart`. Sebaiknya dijadikan token di `SkkwColors` (misal `errorBg`, `errorFg`, `successBg`, `warnFg`).
10. **Beberapa `TextStyle(fontSize: …)` langsung** di layar (Beranda, Peta, SOS) — menurut aturan proyek sebaiknya diambil dari `textTheme`.
11. **`sendSurvey` ada di `SosService`** — pindahkan ke `SurveyService` agar nama sesuai isi.
12. **Skor survei diambil berdasarkan posisi** (`v[0]`…`v[3]`). Mengubah urutan label di map akan diam-diam menukar kolom. Lebih aman memakai key eksplisit.
13. **Test masih sedikit.** Belum ada test untuk `ApiClient.errorMessage`, `_normalPhone`, `MyReport.toJson/fromJson`, dan `waktuRelatif`.
