# Spesifikasi Sistem untuk UML & DFD — Aplikasi Warga SKKW Ngemplak

Dokumen ini adalah bahan baku untuk menggambar diagram UML dan DFD dari aplikasi Flutter `apk_warga` **versi terbaru (19 November 2026, tanpa fitur SOS)**. Isinya disusun dari kode di `lib/` dan endpoint backend Laravel yang dipanggil aplikasi.

Setiap bagian berisi tabel sebagai sumber kebenaran, ditambah kode PlantUML/Mermaid yang bisa langsung ditempel ke [plantuml.com](https://www.plantuml.com/plantuml), [mermaid.live](https://mermaid.live), draw.io (*Arrange → Insert → Advanced → PlantUML/Mermaid*), atau ekstensi VS Code.

---

## Daftar isi

1. [Batas sistem](#1-batas-sistem)
2. [Aktor & entitas eksternal](#2-aktor--entitas-eksternal)
3. [Use case diagram](#3-use-case-diagram)
4. [Class diagram](#4-class-diagram)
5. [Sequence diagram](#5-sequence-diagram)
6. [Activity diagram](#6-activity-diagram)
7. [State machine diagram](#7-state-machine-diagram)
8. [Alur navigasi layar](#8-alur-navigasi-layar)
9. [Component & deployment diagram](#9-component--deployment-diagram)
10. [DFD](#10-dfd)
11. [Kamus data](#11-kamus-data)
12. [Referensi endpoint](#12-referensi-endpoint)

---

## 1. Batas sistem

**SKKW** = Sistem Keamanan dan Kewaspadaan Wilayah, Kecamatan Ngemplak, Kabupaten Boyolali.

| Di dalam sistem (digambar detail) | Di luar sistem (entitas eksternal) |
|---|---|
| Aplikasi Flutter `apk_warga` (layar, service, model, penyimpanan lokal) | Backend Laravel + MySQL (`C:\Aplikasi_SKKW\skkw-ngemplak`) |
| | Web admin (Polsek, Damkar, Kecamatan, Desa) |
| | GPS perangkat, kamera/galeri, aplikasi Telepon, Google Maps |

Untuk DFD tingkat sistem penuh, backend boleh digambar sebagai bagian sistem. Bagian [10](#10-dfd) memberikan dua versi.

**Fitur aplikasi versi terbaru:**

| No | Fitur | Butuh login |
|---|---|---|
| F1 | Daftar akun warga | Tidak |
| F2 | Masuk (login) dengan nomor HP/email | Tidak |
| F3 | Masuk otomatis (token tersimpan) | — |
| F4 | Melihat Beranda: skor RSI desa, peringatan dini, kejadian terkini | Ya |
| F5 | Melihat peta risiko 12 desa + fasilitas umum | Ya |
| F6 | Mengirim laporan kejadian (GPS/alamat manual, maks. 5 foto) | Ya |
| F7 | Melihat daftar & status laporan saya | Ya |
| F8 | Melacak laporan dengan kode lacak | Ya |
| F9 | Melihat notifikasi (peringatan dini + update laporan) | Ya |
| F10 | Mengisi survei kepuasan layanan | Ya |
| F11 | Melihat profil & mengatur preferensi | Ya |
| F12 | Keluar (logout) | Ya |
| F13 | Telepon 112 | Tidak |
| F14 | Petunjuk arah ke desa/fasilitas (Google Maps) | Ya |

> Fitur SOS sudah **dihapus** dari aplikasi. Endpoint `/public/sos` masih ada di backend tetapi tidak dipanggil aplikasi, jadi jangan digambar di diagram aplikasi.

---

## 2. Aktor & entitas eksternal

| Aktor / entitas | Jenis | Peran |
|---|---|---|
| **Warga (tamu)** | Aktor utama | Belum login. Bisa daftar, masuk, telepon 112 |
| **Warga (terautentikasi)** | Aktor utama | Turunan (generalisasi) dari Warga tamu. Memakai semua fitur |
| **Server SKKW (Laravel API)** | Aktor sekunder / sistem eksternal | Autentikasi, menyimpan laporan & survei, menghitung RSI, data peta |
| **Admin / Petugas** (web admin) | Aktor sekunder tidak langsung | Mengubah status laporan; hasilnya dibaca aplikasi lewat kode lacak |
| **Layanan GPS** | Sistem eksternal | Koordinat lokasi (`geolocator`) |
| **Kamera / Galeri** | Sistem eksternal | Foto bukti (`image_picker`) |
| **Aplikasi Telepon** | Sistem eksternal | Panggilan `tel:112` (`url_launcher`) |
| **Google Maps** | Sistem eksternal | Petunjuk arah (`url_launcher`) |
| **OpenStreetMap** | Sistem eksternal | Tile peta (`flutter_map`) |

---

## 3. Use case diagram

### 3.1 Daftar use case

| ID | Use case | Aktor | Relasi |
|---|---|---|---|
| UC01 | Daftar akun | Warga tamu, Server | `<<include>>` UC15 Muat daftar desa |
| UC02 | Masuk | Warga tamu, Server | — |
| UC03 | Masuk otomatis | Warga, Server | Dijalankan di Splash |
| UC04 | Lihat Beranda | Warga | `<<include>>` UC16 Lihat kejadian terkini; `<<extend>>` UC17 Tampilkan peringatan dini (bila RSI ≥ 65) |
| UC05 | Lihat peta risiko | Warga, Server, OpenStreetMap | `<<extend>>` UC18 Lihat detail desa; `<<extend>>` UC19 Lihat detail fasilitas; `<<extend>>` UC20 Tampilkan lokasi saya |
| UC06 | Kirim laporan | Warga, Server, GPS, Kamera/Galeri | `<<include>>` UC15 Muat daftar desa; `<<include>>` UC21 Ambil lokasi GPS; `<<extend>>` UC22 Lampirkan foto |
| UC07 | Lihat status laporan saya | Warga, Server | `<<include>>` UC23 Segarkan status laporan |
| UC08 | Lacak laporan dengan kode | Warga, Server | `<<extend>>` dari UC07 |
| UC09 | Lihat notifikasi | Warga, Server | `<<include>>` UC23 Segarkan status laporan |
| UC10 | Isi survei kepuasan | Warga, Server | — |
| UC11 | Lihat profil | Warga | — |
| UC12 | Atur preferensi (notifikasi, izin lokasi) | Warga | `<<extend>>` dari UC11 |
| UC13 | Keluar | Warga, Server | `<<extend>>` dari UC11 |
| UC14 | Telepon 112 | Warga tamu, Aplikasi Telepon | Dari layar Masuk dan Beranda |
| UC24 | Buka petunjuk arah | Warga, Google Maps | `<<extend>>` dari UC18/UC19 |

### 3.2 Skenario singkat

**UC02 Masuk**
- Prasyarat: punya akun dengan role `masyarakat`.
- Alur utama: isi nomor HP/email + kata sandi → `POST /v1/login` → token disimpan → Beranda.
- Alternatif: data salah (422), bukan akun masyarakat (403), terlalu banyak percobaan (429, maks. 10/menit), server tidak terhubung.

**UC01 Daftar akun**
- Input: nama (≥ 3 huruf), nomor HP (`08…`, 10–13 digit; `+62`/`62` diubah otomatis), email opsional, desa, kata sandi (≥ 8) + konfirmasi.
- Alur utama: `POST /v1/register` → token langsung dikembalikan → Beranda (otomatis masuk).
- Batas: 5 pendaftaran per menit.

**UC06 Kirim laporan**
- Input: jenis kejadian (Kriminalitas, Kebakaran, Bencana alam, Fasilitas umum), urgensi (Darurat/Normal), judul, kronologi, foto (0–5, ≤ 4 MB per foto), jawaban "Apakah Anda berada di wilayah Ngemplak?", identitas/anonim.
- Ya → koordinat GPS wajib dan harus di dalam poligon Ngemplak (dicek di aplikasi, lalu dicek ulang server). Desa ditentukan server dari GPS.
- Tidak → alamat manual + pilih desa.
- Hasil: kode lacak disimpan di perangkat → layar Laporan Terkirim.

**UC07 Lihat status laporan saya**
- Daftar diambil dari penyimpanan lokal (`my_reports`), lalu status setiap laporan diperbarui lewat `GET /public/laporan/lacak/{kode}`.
- Filter tab: Semua, Terkirim, Diproses, Selesai.

### 3.3 PlantUML

```plantuml
@startuml
left to right direction
skinparam packageStyle rectangle
actor "Warga (tamu)" as Tamu
actor "Warga (terautentikasi)" as Warga
Warga -|> Tamu
actor "Server SKKW" as Server <<system>>
actor "GPS" as GPS <<system>>
actor "Kamera/Galeri" as Cam <<system>>
actor "Aplikasi Telepon" as Tel <<system>>
actor "Google Maps" as GMaps <<system>>

rectangle "Aplikasi Warga SKKW" {
  usecase "Daftar akun" as UC01
  usecase "Masuk" as UC02
  usecase "Masuk otomatis" as UC03
  usecase "Lihat Beranda" as UC04
  usecase "Lihat peta risiko" as UC05
  usecase "Kirim laporan" as UC06
  usecase "Lihat status laporan saya" as UC07
  usecase "Lacak laporan dengan kode" as UC08
  usecase "Lihat notifikasi" as UC09
  usecase "Isi survei kepuasan" as UC10
  usecase "Lihat profil" as UC11
  usecase "Atur preferensi" as UC12
  usecase "Keluar" as UC13
  usecase "Telepon 112" as UC14
  usecase "Muat daftar desa" as UC15
  usecase "Tampilkan peringatan dini" as UC17
  usecase "Lihat detail desa / fasilitas" as UC18
  usecase "Ambil lokasi GPS" as UC21
  usecase "Lampirkan foto" as UC22
  usecase "Segarkan status laporan" as UC23
  usecase "Buka petunjuk arah" as UC24
}

Tamu --> UC01
Tamu --> UC02
Tamu --> UC14
Warga --> UC03
Warga --> UC04
Warga --> UC05
Warga --> UC06
Warga --> UC07
Warga --> UC09
Warga --> UC10
Warga --> UC11

UC01 ..> UC15 : <<include>>
UC06 ..> UC15 : <<include>>
UC06 ..> UC21 : <<include>>
UC22 ..> UC06 : <<extend>>
UC17 ..> UC04 : <<extend>>
UC18 ..> UC05 : <<extend>>
UC24 ..> UC18 : <<extend>>
UC07 ..> UC23 : <<include>>
UC09 ..> UC23 : <<include>>
UC08 ..> UC07 : <<extend>>
UC12 ..> UC11 : <<extend>>
UC13 ..> UC11 : <<extend>>

UC01 --> Server
UC02 --> Server
UC03 --> Server
UC05 --> Server
UC06 --> Server
UC10 --> Server
UC13 --> Server
UC23 --> Server
UC21 --> GPS
UC22 --> Cam
UC14 --> Tel
UC24 --> GMaps
@enduml
```

---

## 4. Class diagram

Aplikasi memakai arsitektur berlapis: **Screen (boundary) → Service (control) → ApiClient → Server**, dengan **Model (entity)** sebagai data yang dipertukarkan. Semua service dan `ApiClient` memakai pola **Singleton** (`static final instance`).

### 4.1 Lapisan core

| Kelas | Atribut | Method | Catatan |
|---|---|---|---|
| `AppConfig` | `-_override: String` (dari `--dart-define=API_URL`)<br>`+appPackage: String` | `+baseUrl: String` (getter statis) | Android → `http://127.0.0.1:8000/api`; web/Windows → `http://localhost:8000/api` |
| `ApiClient` «singleton» | `+instance: ApiClient`<br>`+dio: Dio`<br>`+storage: FlutterSecureStorage`<br>`+onUnauthorized: Function?` | `+errorMessage(e: Object): String` (statis) | Interceptor menambah header `Authorization: Bearer <token>`. Respons 401 → hapus token → `onUnauthorized()` |
| `SkkwColors` | 12 token warna + 4 warna risiko | `+riskColor(score): Color`<br>`+riskLabel(score): String`<br>`+riskPill(score): (Color, Color)` | Ambang RSI: ≥85 Kritis, ≥65 Tinggi, ≥40 Sedang, sisanya Aman |
| `utils.dart` (fungsi top-level) | — | `ambilLokasi()`, `titikDalamPoligon()`, `telepon112()`, `bukaArah()`, `formatTanggal()`, `waktuRelatif()`, `showSnack()`, `toInt()`, `toDouble()`, `parseDate()` | Bisa digambar sebagai kelas «utility» `Utils` |

### 4.2 Lapisan model (entity)

| Kelas | Atribut | Method |
|---|---|---|
| `AppUser` | `+id: int`<br>`+name: String`<br>`+email: String?`<br>`+phone: String?`<br>`+region: UserRegion?` | `+initials: String` (getter)<br>`+fromJson(j): AppUser` |
| `UserRegion` | `+id: int`<br>`+name: String`<br>`+riskScore: int`<br>`+riskStatus: String` | `+fromJson(j): UserRegion` |
| `Region` | `+id: int`<br>`+name: String`<br>`+center: LatLng`<br>`+boundary: List<LatLng>`<br>`+riskScore: int`<br>`+riskStatus: String`<br>`+dominantIssue: String?`<br>`+daruratKejadian: int`<br>`+daruratSos: int` | `+darurat: bool` (getter)<br>`+fromJson(j): Region` |
| `Landmark` | `+name: String`<br>`+category: String`<br>`+point: LatLng`<br>`+description: String?` | `+fromJson(j): Landmark` |
| `MapData` | `+regions: List<Region>`<br>`+landmarks: List<Landmark>` | — |
| `PublicReport` | `+id: int`<br>`+title: String`<br>`+category: String`<br>`+status: String`<br>`+createdAt: DateTime?`<br>`+regionName: String?` | `+fromJson(j): PublicReport` |
| `MyReport` | `+code: String`<br>`+title: String`<br>`+category: String`<br>`+regionName: String`<br>`+createdAt: DateTime`<br>`+status: String` (bisa berubah) | `+toJson(): Map`<br>`+fromJson(j): MyReport` |
| `ReportStatus` | `+label: String`<br>`+bg: Color`<br>`+fg: Color` | `+from(s: String?): ReportStatus` (statis)<br>Konstanta: `terkirim`, `diproses`, `selesai`, `ditolak` |
| `JenisLaporan` | `+label: String`<br>`+value: String`<br>`+icon: IconData` | `+all: List<JenisLaporan>` (statis)<br>`+iconFor(category): IconData` (statis) |

`daruratSos` tetap ada karena backend masih mengirim jumlah SOS aktif per desa di `/public/peta`. Aplikasi hanya membacanya untuk mewarnai peta.

### 4.3 Lapisan service (control)

| Kelas «singleton» | Atribut | Method | Endpoint / penyimpanan |
|---|---|---|---|
| `AuthService` | `-_api: ApiClient`<br>`+user: ValueNotifier<AppUser?>` | `+login(login, password): Future<AppUser>`<br>`+register(name, phone, email?, regionId, password): Future<AppUser>`<br>`+hasToken(): Future<bool>`<br>`+me(): Future<AppUser?>`<br>`+logout(): Future<void>`<br>`-_saveSession(data): Future<AppUser>` | `POST /v1/login`, `POST /v1/register`, `GET /v1/me`, `POST /v1/logout`; kunci lokal `token` |
| `MapService` | `-_cache: MapData?` | `+load(refresh = false): Future<MapData>` | `GET /public/peta` (hasil di-cache di memori) |
| `ReportService` | `-_api: ApiClient`<br>`-_storeKey = 'my_reports'` | `+publicReports(): Future<List<PublicReport>>`<br>`+submit(...): Future<String>`<br>`+track(code): Future<Map?>`<br>`+myReports(): Future<List<MyReport>>`<br>`+refreshMyReports(): Future<List<MyReport>>`<br>`+addByCode(code): Future<void>`<br>`-_saveMine(r): Future<void>`<br>`-_writeAll(list): Future<void>` | `GET/POST /public/laporan`, `GET /public/laporan/lacak/{kode}`; kunci lokal `my_reports` |
| `SurveiService` | — | `+sendSurvey(regionId, name, keamanan, respon, petugas, transparansi, comment?): Future<void>` | `POST /public/survei` |

### 4.4 Lapisan screen (boundary)

| Kelas | Jenis | Memakai | Membuka |
|---|---|---|---|
| `SkkwApp` | StatelessWidget | `buildSkkwTheme()` | Route `/`, `/login`, `/home` |
| `SplashScreen` | Stateful | `AuthService.me()` | `/login` atau `/home` |
| `LoginScreen` | Stateful | `AuthService.login()`, `telepon112()` | `/home`, `DaftarScreen` |
| `DaftarScreen` | Stateful | `MapService.load()`, `AuthService.register()` | `/home` |
| `HomeShell` | Stateful | — | Tab: `BerandaScreen`, `PetaScreen`, `StatusLaporanScreen`, `ProfilScreen` |
| `BerandaScreen` | Stateful | `ReportService.publicReports()`, `AuthService.me()`, `AuthService.user` | `BuatLaporanScreen`, `NotifikasiScreen`, tab Peta/Laporan |
| `PetaScreen` | Stateful | `MapService.load()`, `ambilLokasi()`, `bukaArah()` | Bottom sheet `_RegionSheet` / detail fasilitas |
| `BuatLaporanScreen` | Stateful | `MapService.load()`, `ambilLokasi()`, `ImagePicker`, `titikDalamPoligon()`, `ReportService.submit()` | `LaporanTerkirimScreen` |
| `LaporanTerkirimScreen` | Stateless | — (menerima `code, title, jenis, regionName, urgency`) | kembali |
| `StatusLaporanScreen` | Stateful (state publik `StatusLaporanScreenState`) | `ReportService.myReports()`, `refreshMyReports()`, `addByCode()` | `BuatLaporanScreen` |
| `NotifikasiScreen` | Stateful | `ReportService.refreshMyReports()`, `AuthService.user` | — |
| `ProfilScreen` | Stateful | `AuthService.user`, `AuthService.logout()`, `ApiClient.storage` (`pref_notif`), `Geolocator` | `SurveiScreen`, `/login` |
| `SurveiScreen` | Stateful | `SurveiService.sendSurvey()`, `AuthService.user` | kembali |

**Widget bersama** (`lib/widgets/`): `Pill(label, bg, fg, icon?)`, `RiskPill(score)`, `StatusPill(status)`, `SectionLabel(text, trailing?)`, `ErrorView(message, onRetry?)`, `EmptyView(icon, title, subtitle?)`, `IconBox(icon, bg, fg, size)`, `BrandMark(size)`.

### 4.5 Relasi antarkelas

| Dari | Ke | Jenis relasi | Multiplisitas |
|---|---|---|---|
| `AppUser` | `UserRegion` | Komposisi | 1 → 0..1 |
| `MapData` | `Region` | Agregasi | 1 → 12 (0..*) |
| `MapData` | `Landmark` | Agregasi | 1 → 0..* |
| `AuthService` | `AppUser` | Asosiasi (menyimpan sesi di `user`) | 1 → 0..1 |
| `MapService` | `MapData` | Asosiasi (cache) | 1 → 0..1 |
| `ReportService` | `PublicReport`, `MyReport` | Dependensi (membuat) | — |
| `AuthService`, `MapService`, `ReportService`, `SurveiService` | `ApiClient` | Dependensi | — |
| `PublicReport`, `MyReport` | `ReportStatus` | Dependensi (`ReportStatus.from(status)`) | — |
| Setiap `*Screen` | Service terkait | Dependensi | — |
| `HomeShell` | `BerandaScreen`, `PetaScreen`, `StatusLaporanScreen`, `ProfilScreen` | Komposisi (`IndexedStack`) | 1 → 1 masing-masing |

### 4.6 PlantUML

```plantuml
@startuml
skinparam classAttributeIconSize 0
hide empty members

package core {
  class AppConfig {
    -_override: String
    +appPackage: String
    +{static} baseUrl(): String
  }
  class ApiClient <<singleton>> {
    +instance: ApiClient
    +dio: Dio
    +storage: FlutterSecureStorage
    +onUnauthorized: Function?
    +{static} errorMessage(e: Object): String
  }
  class SkkwColors {
    +{static} riskColor(score: int): Color
    +{static} riskLabel(score: int): String
    +{static} riskPill(score: int): (Color, Color)
  }
  class Utils <<utility>> {
    +ambilLokasi(izinkanPosisiTerakhir: bool): Position
    +titikDalamPoligon(titik: LatLng, poligon: List<LatLng>): bool
    +telepon112()
    +bukaArah(lat: double, lng: double)
  }
}

package models {
  class AppUser {
    +id: int
    +name: String
    +email: String?
    +phone: String?
    +initials(): String
  }
  class UserRegion {
    +id: int
    +name: String
    +riskScore: int
    +riskStatus: String
  }
  class Region {
    +id: int
    +name: String
    +center: LatLng
    +boundary: List<LatLng>
    +riskScore: int
    +riskStatus: String
    +dominantIssue: String?
    +daruratKejadian: int
    +daruratSos: int
    +darurat(): bool
  }
  class Landmark {
    +name: String
    +category: String
    +point: LatLng
    +description: String?
  }
  class MapData
  class PublicReport {
    +id: int
    +title: String
    +category: String
    +status: String
    +createdAt: DateTime?
    +regionName: String?
  }
  class MyReport {
    +code: String
    +title: String
    +category: String
    +regionName: String
    +createdAt: DateTime
    +status: String
    +toJson(): Map
  }
  class ReportStatus {
    +label: String
    +bg: Color
    +fg: Color
    +{static} from(s: String?): ReportStatus
  }
  class JenisLaporan {
    +label: String
    +value: String
    +icon: IconData
    +{static} all: List<JenisLaporan>
    +{static} iconFor(category: String?): IconData
  }
}

package services {
  class AuthService <<singleton>> {
    +user: ValueNotifier<AppUser?>
    +login(login, password): AppUser
    +register(name, phone, email, regionId, password): AppUser
    +hasToken(): bool
    +me(): AppUser?
    +logout()
    -_saveSession(data): AppUser
  }
  class MapService <<singleton>> {
    -_cache: MapData?
    +load(refresh: bool): MapData
  }
  class ReportService <<singleton>> {
    -_storeKey: String = "my_reports"
    +publicReports(): List<PublicReport>
    +submit(...): String
    +track(code): Map?
    +myReports(): List<MyReport>
    +refreshMyReports(): List<MyReport>
    +addByCode(code)
    -_saveMine(r: MyReport)
    -_writeAll(list: List<MyReport>)
  }
  class SurveiService <<singleton>> {
    +sendSurvey(regionId, name, keamanan, respon, petugas, transparansi, comment)
  }
}

AppUser *-- "0..1" UserRegion
MapData o-- "0..*" Region
MapData o-- "0..*" Landmark
AuthService --> "0..1" AppUser : user
MapService --> "0..1" MapData : cache
ReportService ..> PublicReport : membuat
ReportService ..> MyReport : membuat
MyReport ..> ReportStatus
PublicReport ..> ReportStatus
AuthService ..> ApiClient
MapService ..> ApiClient
ReportService ..> ApiClient
SurveiService ..> ApiClient
ApiClient ..> AppConfig
@enduml
```

---

## 5. Sequence diagram

### 5.1 Masuk (login)

| # | Dari | Ke | Pesan |
|---|---|---|---|
| 1 | Warga | `LoginScreen` | isi nomor HP/email + kata sandi, tekan **Masuk** |
| 2 | `LoginScreen` | `LoginScreen` | validasi form (tidak kosong) |
| 3 | `LoginScreen` | `AuthService` | `login(login, password)` |
| 4 | `AuthService` | `ApiClient` | `POST /v1/login {login, password, device_name}` |
| 5 | `ApiClient` | Server | HTTP request |
| 6 | Server | `ApiClient` | `200 {token, user}` / `422` / `403` / `429` |
| 7 | `AuthService` | `FlutterSecureStorage` | `write('token', token)` |
| 8 | `AuthService` | `AuthService.user` | set `AppUser` |
| 9 | `LoginScreen` | Navigator | `pushReplacementNamed('/home')` |
| 9a | `LoginScreen` | Warga | (gagal) kotak error berisi `ApiClient.errorMessage(e)` |

```plantuml
@startuml
actor Warga
boundary LoginScreen
control AuthService
participant ApiClient
database "SecureStorage" as SS
participant "Server SKKW" as Server

Warga -> LoginScreen : isi data, tekan Masuk
LoginScreen -> LoginScreen : validasi form
LoginScreen -> AuthService : login(login, password)
AuthService -> ApiClient : POST /v1/login
ApiClient -> Server : {login, password, device_name}
alt kredensial benar
  Server --> ApiClient : 200 {token, user}
  ApiClient --> AuthService : response
  AuthService -> SS : write("token")
  AuthService -> AuthService : user.value = AppUser
  AuthService --> LoginScreen : AppUser
  LoginScreen -> LoginScreen : pushReplacementNamed("/home")
else salah / ditolak
  Server --> ApiClient : 422 / 403 / 429
  ApiClient --> LoginScreen : DioException
  LoginScreen --> Warga : tampilkan pesan error
end
@enduml
```

### 5.2 Masuk otomatis (Splash)

```plantuml
@startuml
boundary SplashScreen
control AuthService
participant ApiClient
database "SecureStorage" as SS
participant "Server SKKW" as Server

SplashScreen -> AuthService : me()
AuthService -> SS : read("token")
alt token tidak ada
  AuthService --> SplashScreen : null
  SplashScreen -> SplashScreen : ke /login
else token ada
  AuthService -> ApiClient : GET /v1/me (Bearer token)
  ApiClient -> Server : request
  alt token valid
    Server --> AuthService : 200 {user}
    AuthService -> AuthService : user.value = AppUser
    SplashScreen -> SplashScreen : ke /home
  else 401 / 403
    Server --> ApiClient : 401
    ApiClient -> SS : delete("token")
    SplashScreen -> SplashScreen : ke /login
  else server mati
    SplashScreen -> SplashScreen : tampilkan "Tidak dapat terhubung" + Coba lagi
  end
end
@enduml
```

### 5.3 Daftar akun

```plantuml
@startuml
actor Warga
boundary DaftarScreen
control MapService
control AuthService
participant ApiClient
database "SecureStorage" as SS
participant "Server SKKW" as Server

DaftarScreen -> MapService : load()
MapService -> ApiClient : GET /public/peta
ApiClient -> Server : request
Server --> MapService : regions, landmarks
MapService --> DaftarScreen : MapData (daftar desa)
Warga -> DaftarScreen : isi nama, HP, email, desa, sandi
DaftarScreen -> DaftarScreen : validasi + normalisasi HP (08…)
DaftarScreen -> AuthService : register(...)
AuthService -> ApiClient : POST /v1/register
ApiClient -> Server : data akun
Server --> AuthService : 201 {token, user}
AuthService -> SS : write("token")
DaftarScreen -> DaftarScreen : pushNamedAndRemoveUntil("/home")
@enduml
```

### 5.4 Kirim laporan

```plantuml
@startuml
actor Warga
boundary BuatLaporanScreen as UI
control MapService
participant "GPS" as GPS
participant "Kamera/Galeri" as Cam
control ReportService
participant ApiClient
database "SecureStorage" as SS
participant "Server SKKW" as Server
boundary LaporanTerkirimScreen as Done

UI -> MapService : load() (daftar desa + poligon)
UI -> GPS : ambilLokasi(izinkanPosisiTerakhir: false)
GPS --> UI : latitude, longitude
opt lampirkan foto
  Warga -> UI : tambah foto
  UI -> Cam : pickImage / pickMultiImage
  Cam --> UI : XFile (≤ 4 MB, maks. 5)
end
Warga -> UI : pilih jenis, urgensi, isi judul & kronologi, Kirim
UI -> UI : validasi form
alt di wilayah Ngemplak = Ya
  UI -> UI : titikDalamPoligon(GPS, boundary desa)
  note right: di luar poligon → snackbar, berhenti
end
UI -> ReportService : submit(...)
ReportService -> ApiClient : POST /public/laporan (multipart, photos[])
ApiClient -> Server : form data
Server -> Server : validasi, tentukan desa dari GPS,\nsimpan foto, klasifikasi sentimen
Server --> ReportService : 201 {tracking_code}
ReportService -> SS : simpan MyReport ke "my_reports"
ReportService --> UI : kode lacak
UI -> Done : pushReplacement(code, title, jenis, desa, urgensi)
@enduml
```

### 5.5 Lihat & segarkan status laporan

```plantuml
@startuml
actor Warga
boundary StatusLaporanScreen as UI
control ReportService
database "SecureStorage" as SS
participant ApiClient
participant "Server SKKW" as Server

Warga -> UI : buka tab Laporan
UI -> ReportService : myReports()
ReportService -> SS : read("my_reports")
ReportService --> UI : daftar lokal (tampil dulu)
UI -> ReportService : refreshMyReports()
loop setiap MyReport
  ReportService -> ApiClient : GET /public/laporan/lacak/{kode}
  ApiClient -> Server : request
  Server --> ReportService : {title, status, category, created_at} / 404
  ReportService -> ReportService : perbarui status
end
ReportService -> SS : write("my_reports")
ReportService --> UI : daftar terbaru
opt Lacak dengan ID
  Warga -> UI : masukkan kode
  UI -> ReportService : addByCode(kode)
  ReportService -> ApiClient : GET /public/laporan/lacak/{kode}
  alt ditemukan
    ReportService -> SS : simpan ke "my_reports"
  else 404
    ReportService --> UI : "Kode laporan tidak ditemukan."
  end
end
@enduml
```

### 5.6 Survei kepuasan

```plantuml
@startuml
actor Warga
boundary ProfilScreen
boundary SurveiScreen
control AuthService
control SurveiService
participant ApiClient
participant "Server SKKW" as Server

Warga -> ProfilScreen : ketuk "Survei kepuasan layanan"
ProfilScreen -> SurveiScreen : push
Warga -> SurveiScreen : atur 4 slider (0–100), komentar opsional, Kirim
SurveiScreen -> AuthService : user.value (region.id, name)
alt akun belum terhubung ke desa
  SurveiScreen --> Warga : "Akun belum terhubung ke desa."
else
  SurveiScreen -> SurveiService : sendSurvey(...)
  SurveiService -> ApiClient : POST /public/survei
  ApiClient -> Server : skor + komentar
  Server --> SurveiService : 201
  SurveiScreen --> Warga : "Terima kasih, survei terkirim." lalu kembali
end
@enduml
```

### 5.7 Keluar & token kedaluwarsa

```plantuml
@startuml
actor Warga
boundary ProfilScreen
control AuthService
participant ApiClient
database "SecureStorage" as SS
participant "Server SKKW" as Server

== Keluar ==
Warga -> ProfilScreen : tekan Keluar, konfirmasi
ProfilScreen -> AuthService : logout()
AuthService -> ApiClient : POST /v1/logout
ApiClient -> Server : hapus token di server
note right: gagal pun tetap lanjut
AuthService -> SS : delete("token")
AuthService -> AuthService : user.value = null
ProfilScreen -> ProfilScreen : pushNamedAndRemoveUntil("/login")

== Token kedaluwarsa (request apa pun) ==
ApiClient -> Server : request + Bearer token
Server --> ApiClient : 401
ApiClient -> SS : delete("token")
ApiClient -> ApiClient : onUnauthorized()
note right: user = null, navigasi ke /login
@enduml
```

---

## 6. Activity diagram

### 6.1 Kirim laporan

```plantuml
@startuml
start
:Buka Buat Laporan;
fork
  :Muat daftar desa (GET /public/peta);
fork again
  :Ambil lokasi GPS;
end fork
:Pilih jenis kejadian & urgensi;
:Isi judul & kronologi;
if (Lampirkan foto?) then (ya)
  :Pilih kamera/galeri;
  :Lewati foto > 4 MB, batasi 5 foto;
endif
if (Berada di wilayah Ngemplak?) then (Ya)
  if (GPS sudah didapat?) then (tidak)
    :Snackbar "Lokasi GPS belum didapat";
    stop
  endif
  if (GPS di dalam poligon Ngemplak?) then (tidak)
    :Snackbar "di luar Kecamatan Ngemplak";
    stop
  endif
else (Tidak)
  :Isi alamat manual (≥ 10 karakter);
  :Pilih desa lokasi kejadian;
endif
if (Anonim?) then (ya)
  :reporter_name = kosong;
else (tidak)
  :reporter_name = nama akun;
endif
:Sisipkan "[Urgensi: …]" di awal kronologi;
:POST /public/laporan (multipart);
if (Berhasil?) then (ya)
  :Simpan kode lacak ke my_reports;
  :Tampilkan Laporan Terkirim;
else (tidak)
  :Snackbar pesan error;
endif
stop
@enduml
```

### 6.2 Membuka aplikasi

```plantuml
@startuml
start
:Splash;
if (Token tersimpan?) then (tidak)
  :Layar Masuk;
else (ya)
  :GET /v1/me;
  if (Respons?) then (200)
    :Beranda;
  elseif (401/403) then
    :Hapus token;
    :Layar Masuk;
  else (gagal koneksi)
    :Pesan error + tombol Coba lagi;
  endif
endif
stop
@enduml
```

---

## 7. State machine diagram

### 7.1 Status laporan (tampilan di aplikasi)

Status mentah dari backend dipetakan oleh `ReportStatus.from()`:

| Status backend | Status di aplikasi |
|---|---|
| `pending` dan nilai lain | **Terkirim** |
| `assigned`, `diproses`, `processing` | **Diproses** |
| `resolved`, `selesai`, `done` | **Selesai** |
| `rejected`, `ditolak`, `palsu` | **Ditolak** |

```plantuml
@startuml
[*] --> Terkirim : laporan dikirim warga
Terkirim --> Diproses : petugas menugaskan (web admin)
Terkirim --> Ditolak : ditandai tidak valid
Diproses --> Selesai : kasus ditangani
Diproses --> Ditolak : ditandai tidak valid
Selesai --> [*]
Ditolak --> [*]
@enduml
```

### 7.2 Sesi pengguna

```plantuml
@startuml
[*] --> BelumMasuk
BelumMasuk --> Masuk : login / daftar berhasil
Masuk --> BelumMasuk : Keluar
Masuk --> BelumMasuk : server membalas 401
[*] --> MemeriksaToken : aplikasi dibuka, token ada
MemeriksaToken --> Masuk : GET /v1/me 200
MemeriksaToken --> BelumMasuk : 401 / 403
@enduml
```

---

## 8. Alur navigasi layar

```mermaid
flowchart TD
    Splash -->|token valid| Home
    Splash -->|tidak ada token / 401| Login
    Login -->|Masuk berhasil| Home
    Login -->|Daftar sekarang| Daftar
    Daftar -->|berhasil| Home
    Login -->|Telepon 112| Tel[(Aplikasi Telepon)]

    subgraph Home[HomeShell: navigasi bawah 4 tab]
      T0[0 Beranda]
      T1[1 Peta]
      T2[2 Laporan]
      T3[3 Profil]
    end

    T0 --> Notifikasi
    T0 --> BuatLaporan
    T0 -->|kartu RSI / pintasan Peta| T1
    T0 -->|pintasan Status Laporan| T2
    T0 -->|Telepon 112| Tel
    T1 -->|ketuk desa / fasilitas| Sheet[Bottom sheet detail]
    Sheet -->|Petunjuk arah| GMaps[(Google Maps)]
    T2 -->|Buat laporan| BuatLaporan
    BuatLaporan -->|berhasil| Terkirim[LaporanTerkirim]
    T3 --> Survei
    T3 -->|Keluar| Login
```

| Route bernama (`main.dart`) | Layar |
|---|---|
| `/` | `SplashScreen` |
| `/login` | `LoginScreen` |
| `/home` | `HomeShell` |

Layar lain dibuka dengan `Navigator.push(MaterialPageRoute(...))`.

---

## 9. Component & deployment diagram

### 9.1 Komponen

```plantuml
@startuml
package "Aplikasi Warga (Flutter)" {
  [Screens] --> [Services]
  [Screens] --> [Widgets]
  [Screens] --> [Models]
  [Services] --> [Models]
  [Services] --> [ApiClient]
  [ApiClient] --> [SecureStorage]
  [Screens] --> [Utils]
}
[ApiClient] --> [Laravel API] : HTTP/JSON (Dio)
[Utils] --> [GPS] : geolocator
[Screens] --> [Kamera/Galeri] : image_picker
[Utils] --> [Telepon / Google Maps] : url_launcher
[Screens] --> [OpenStreetMap] : flutter_map
@enduml
```

### 9.2 Deployment

```plantuml
@startuml
node "HP Android / Browser" {
  artifact "apk_warga (Flutter)"
  database "flutter_secure_storage\n(token, my_reports, pref_notif)"
}
node "Server / Laptop pengembangan" {
  node "PHP: php artisan serve :8000" {
    artifact "Laravel skkw-ngemplak"
  }
  database "MySQL"
  folder "storage/app/public/laporan\n(foto bukti)"
}
node "Browser admin" {
  artifact "Web admin (Blade + Leaflet)"
}
"apk_warga (Flutter)" --> "Laravel skkw-ngemplak" : HTTP /api
"Web admin (Blade + Leaflet)" --> "Laravel skkw-ngemplak" : HTTP
"Laravel skkw-ngemplak" --> "MySQL"
@enduml
```

Alamat API: Android `http://127.0.0.1:8000/api` (via `adb reverse`), web/Windows `http://localhost:8000/api`, atau `--dart-define=API_URL=...`.

---

## 10. DFD

### 10.1 Simbol yang dipakai

| Simbol | Notasi Yourdon/DeMarco | Notasi Gane-Sarson |
|---|---|---|
| Entitas eksternal | Persegi | Persegi berbayang |
| Proses | Lingkaran | Persegi sudut bulat |
| Data store | Dua garis sejajar | Persegi terbuka kiri, diberi kode `D1…` |
| Aliran data | Panah berlabel | Panah berlabel |

### 10.2 Entitas eksternal

| Kode | Entitas |
|---|---|
| E1 | Warga |
| E2 | Admin / Petugas (web admin) |
| E3 | Layanan GPS |
| E4 | Kamera / Galeri |
| E5 | Layanan eksternal (Telepon, Google Maps, OpenStreetMap) |

### 10.3 Data store

Gunakan **D1–D3** bila hanya menggambar aplikasi mobile (server sebagai entitas eksternal). Tambahkan **D4–D9** bila menggambar sistem penuh (aplikasi + backend).

| Kode | Data store | Lokasi | Isi |
|---|---|---|---|
| D1 | Token sesi | HP (`flutter_secure_storage`, kunci `token`) | Bearer token Sanctum |
| D2 | Laporan saya | HP (kunci `my_reports`) | JSON daftar `MyReport` |
| D3 | Preferensi | HP (kunci `pref_notif`) | `true`/`false` |
| D4 | Pengguna | MySQL `users` + `personal_access_tokens` | Akun warga & token |
| D5 | Wilayah | MySQL `regions` | 12 desa, poligon, skor RSI |
| D6 | Fasilitas umum | MySQL `landmarks` | Nama, kategori, koordinat |
| D7 | Laporan masyarakat | MySQL `community_reports` + folder `storage/app/public/laporan` | Laporan, kode lacak, status, foto |
| D8 | Survei | MySQL `survey_responses` | Skor 4 aspek + komentar |
| D9 | Kejadian & SOS | MySQL `incidents`, `sos_reports` | Hanya **dibaca** untuk status darurat peta |

### 10.4 DFD Level 0 (diagram konteks)

Satu proses: **0. Aplikasi Warga SKKW**.

| Dari | Ke | Aliran data |
|---|---|---|
| Warga | Sistem | data pendaftaran, kredensial login, data laporan, kode lacak, jawaban survei, perintah keluar |
| Sistem | Warga | info akun, skor RSI & peringatan dini, peta risiko, kejadian terkini, kode lacak, status laporan, notifikasi, pesan error |
| Layanan GPS | Sistem | koordinat lokasi |
| Kamera/Galeri | Sistem | foto bukti |
| Sistem | Layanan eksternal | panggilan 112, koordinat tujuan petunjuk arah, permintaan tile peta |
| Admin/Petugas | Sistem | perubahan status laporan, skor RSI desa |
| Sistem | Admin/Petugas | laporan baru, hasil survei |

Versi "aplikasi saja": ganti Admin/Petugas dengan entitas **Server SKKW** yang menerima permintaan API dan mengembalikan JSON.

```mermaid
flowchart LR
    W[Warga]
    A[Admin / Petugas]
    G[Layanan GPS]
    K[Kamera / Galeri]
    X[Layanan eksternal<br/>Telepon, Google Maps, OSM]
    P((0<br/>Aplikasi Warga<br/>SKKW))

    W -- "data daftar, kredensial,<br/>data laporan, kode lacak, survei" --> P
    P -- "info akun, RSI, peringatan,<br/>peta, status laporan, notifikasi" --> W
    G -- koordinat --> P
    K -- foto bukti --> P
    P -- "panggilan 112, tujuan arah,<br/>permintaan tile" --> X
    A -- "status laporan, skor RSI" --> P
    P -- "laporan baru, hasil survei" --> A
```

### 10.5 DFD Level 1

| No | Proses | Input (dari) | Output (ke) | Data store |
|---|---|---|---|---|
| 1.0 | **Kelola Autentikasi** (daftar, masuk, masuk otomatis, keluar) | kredensial / data daftar (Warga) | info akun, pesan error (Warga) | tulis/baca/hapus D1; baca/tulis D4; baca D5 (daftar desa) |
| 2.0 | **Tampilkan Informasi Risiko** (Beranda, peta, peringatan dini) | permintaan Beranda/Peta (Warga), koordinat (GPS) | RSI, peringatan, kejadian terkini, peta (Warga); tujuan arah, tile (Layanan eksternal) | baca D4 (desa user), D5, D6, D7 (50 laporan terbaru), D9 |
| 3.0 | **Kelola Laporan** (kirim laporan) | data laporan (Warga), koordinat (GPS), foto (Kamera) | kode lacak (Warga); laporan baru (Admin) | baca D5 (poligon); tulis D7; tulis D2 |
| 4.0 | **Pantau Status Laporan** (daftar laporan saya, lacak kode, notifikasi) | kode lacak (Warga); status laporan (Admin) | status laporan, notifikasi (Warga) | baca/tulis D2; baca D7; baca D4 (RSI desa untuk peringatan) |
| 5.0 | **Kelola Survei** | jawaban survei (Warga) | konfirmasi (Warga); hasil survei (Admin) | baca D4 (desa & nama user); tulis D8 |
| 6.0 | **Kelola Profil & Preferensi** | perubahan preferensi (Warga) | data akun (Warga) | baca D4; baca/tulis D3 |

```mermaid
flowchart LR
    W[Warga]
    A[Admin / Petugas]
    G[Layanan GPS]
    K[Kamera / Galeri]
    X[Layanan eksternal]

    P1((1.0<br/>Kelola<br/>Autentikasi))
    P2((2.0<br/>Tampilkan<br/>Informasi Risiko))
    P3((3.0<br/>Kelola<br/>Laporan))
    P4((4.0<br/>Pantau Status<br/>Laporan))
    P5((5.0<br/>Kelola<br/>Survei))
    P6((6.0<br/>Kelola Profil &<br/>Preferensi))

    D1[(D1 Token sesi)]
    D2[(D2 Laporan saya)]
    D3[(D3 Preferensi)]
    D4[(D4 Pengguna)]
    D5[(D5 Wilayah)]
    D6[(D6 Fasilitas umum)]
    D7[(D7 Laporan masyarakat)]
    D8[(D8 Survei)]
    D9[(D9 Kejadian & SOS)]

    W -- kredensial / data daftar --> P1
    P1 -- info akun / error --> W
    P1 <--> D1
    P1 <--> D4
    D5 -- daftar desa --> P1

    W -- buka Beranda / Peta --> P2
    G -- koordinat --> P2
    D4 -- desa & RSI user --> P2
    D5 -- desa, poligon, RSI --> P2
    D6 -- fasilitas --> P2
    D7 -- kejadian terkini --> P2
    D9 -- jumlah darurat 24 jam --> P2
    P2 -- RSI, peringatan, peta --> W
    P2 -- tujuan arah, tile --> X

    W -- data laporan --> P3
    G -- koordinat --> P3
    K -- foto --> P3
    D5 -- poligon desa --> P3
    P3 -- laporan baru --> D7
    P3 -- kode lacak --> D2
    P3 -- kode lacak --> W
    D7 -- laporan baru --> A

    W -- kode lacak --> P4
    A -- ubah status --> D7
    D7 -- status --> P4
    P4 <--> D2
    D4 -- RSI desa --> P4
    P4 -- status / notifikasi --> W

    W -- jawaban survei --> P5
    D4 -- desa & nama --> P5
    P5 -- hasil survei --> D8
    P5 -- konfirmasi --> W
    D8 -- hasil survei --> A

    W -- preferensi --> P6
    D4 -- data akun --> P6
    P6 <--> D3
    P6 -- data akun --> W
```

### 10.6 DFD Level 2 — Proses 1.0 Kelola Autentikasi

| No | Subproses | Input | Output | Data store |
|---|---|---|---|---|
| 1.1 | Validasi input | kredensial / data daftar | data valid / pesan error | — |
| 1.2 | Daftar akun | data daftar valid | token, data user | baca D5; tulis D4 |
| 1.3 | Verifikasi login | kredensial valid | token, data user / error 422/403/429 | baca D4 |
| 1.4 | Simpan sesi | token | info akun ke Warga | tulis D1 |
| 1.5 | Periksa sesi (Splash) | token tersimpan | data user / ke layar Masuk | baca D1; baca D4 |
| 1.6 | Keluar | perintah keluar | layar Masuk | hapus D1; hapus token di D4 |

### 10.7 DFD Level 2 — Proses 3.0 Kelola Laporan

| No | Subproses | Input | Output | Data store |
|---|---|---|---|---|
| 3.1 | Ambil lokasi | koordinat (GPS) | lat, lng | — |
| 3.2 | Ambil foto | foto (Kamera/Galeri) | foto ≤ 4 MB, maks. 5 | — |
| 3.3 | Validasi laporan | data laporan, lat/lng, jawaban wilayah | laporan valid / pesan error | baca D5 (poligon) |
| 3.4 | Kirim laporan | laporan valid + foto | kode lacak | tulis D7 (server juga menentukan desa dari GPS, menyimpan foto, menghitung sentimen & prioritas) |
| 3.5 | Simpan kode lacak | kode lacak, judul, kategori, desa | konfirmasi Laporan Terkirim | tulis D2 |

### 10.8 DFD Level 2 — Proses 4.0 Pantau Status Laporan

| No | Subproses | Input | Output | Data store |
|---|---|---|---|---|
| 4.1 | Baca laporan lokal | — | daftar `MyReport` | baca D2 |
| 4.2 | Lacak status | kode lacak | status terbaru / tidak ditemukan | baca D7 |
| 4.3 | Perbarui laporan lokal | status terbaru | daftar terbaru | tulis D2 |
| 4.4 | Tambah dengan kode | kode lacak (Warga) | laporan ditambahkan / "Kode laporan tidak ditemukan." | baca D7; tulis D2 |
| 4.5 | Susun notifikasi | RSI desa user, daftar laporan | peringatan dini (RSI ≥ 65) + update laporan | baca D4, D2 |

---

## 11. Kamus data

### 11.1 Penyimpanan lokal (HP)

| Kunci | Tipe | Isi | Ditulis oleh |
|---|---|---|---|
| `token` | String | Bearer token Sanctum | `AuthService._saveSession()`; dihapus `logout()` dan interceptor 401 |
| `my_reports` | String (JSON array) | `[{code, title, category, region_name, created_at, status}]` | `ReportService._writeAll()` |
| `pref_notif` | String | `'true'` / `'false'` | `ProfilScreen` |

### 11.2 Tabel backend yang disentuh aplikasi

| Tabel | Kolom yang relevan | Operasi dari aplikasi |
|---|---|---|
| `users` | `id, name, email, phone, password, role, region_id` | Tambah (daftar), baca (login, `me`) |
| `personal_access_tokens` | `tokenable_id, name, token` | Tambah (login/daftar), hapus (logout) |
| `regions` | `id, name, latitude, longitude, boundary, risk_score, risk_status, dominant_issue` | Baca |
| `landmarks` | `name, category, region_id, latitude, longitude, description` | Baca |
| `community_reports` | `id, region_id, title, body, reporter_name, category, sentiment, priority, status, latitude, longitude, address, alamat_manual, source, tracking_code, photos` | Tambah (kirim laporan), baca (feed publik, lacak) |
| `survey_responses` | `region_id, respondent_name, channel, score_keamanan, score_respon, score_petugas, score_transparansi, comment, sentiment` | Tambah |
| `incidents`, `sos_reports` | — | Dibaca tidak langsung oleh server untuk menghitung `darurat` per desa |

### 11.3 Relasi data (untuk ERD)

```mermaid
erDiagram
    REGIONS ||--o{ USERS : "tempat tinggal"
    REGIONS ||--o{ LANDMARKS : memiliki
    REGIONS ||--o{ COMMUNITY_REPORTS : "lokasi kejadian"
    REGIONS ||--o{ SURVEY_RESPONSES : dinilai
    USERS ||--o{ PERSONAL_ACCESS_TOKENS : memiliki
```

Catatan: `community_reports` dan `survey_responses` **tidak** menyimpan `user_id`. Laporan dihubungkan ke warga hanya lewat kode lacak yang disimpan di HP (D2).

---

## 12. Referensi endpoint

| Method | Endpoint | Auth | Batas | Request | Response sukses | Dipanggil oleh |
|---|---|---|---|---|---|---|
| POST | `/api/v1/register` | — | 5/menit | `name, phone, email?, region_id, password, password_confirmation, device_name` | `{token, user}` | `AuthService.register` |
| POST | `/api/v1/login` | — | 10/menit | `login, password, device_name` | `{token, user}` | `AuthService.login` |
| GET | `/api/v1/me` | Bearer, role `masyarakat` | — | — | `{user}` | `AuthService.me` |
| POST | `/api/v1/logout` | Bearer, role `masyarakat` | — | — | 200 | `AuthService.logout` |
| GET | `/api/public/peta` | — | 30/menit | — | `{regions[], landmarks[], kecamatan}` | `MapService.load` |
| GET | `/api/public/laporan` | — | 30/menit | — | `{data: [50 laporan terbaru]}` | `ReportService.publicReports` |
| POST | `/api/public/laporan` | — | 10/menit | multipart: `di_wilayah_ngemplak, region_id?, address?, title, body, category, reporter_name?, latitude?, longitude?, photos[]` | `201 {message, tracking_code}` | `ReportService.submit` |
| GET | `/api/public/laporan/lacak/{kode}` | — | 30/menit | — | `{data: {title, status, category, created_at}}` / 404 | `ReportService.track` |
| POST | `/api/public/survei` | — | 10/menit | `region_id, respondent_name, score_keamanan, score_respon, score_petugas, score_transparansi, comment?` | `201 {message}` | `SurveiService.sendSurvey` |

**Kode error yang ditangani aplikasi:** 401 (token kedaluwarsa → layar Masuk), 403 (bukan akun masyarakat), 404 (kode lacak tidak ada), 422 (validasi), 429 (terlalu banyak permintaan), dan gagal koneksi/timeout (connect 10 detik, receive 15 detik, upload laporan 60 detik).
