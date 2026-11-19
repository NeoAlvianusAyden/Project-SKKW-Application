# Catatan Pengembangan — Aplikasi Warga SKKW (Flutter)

Rangkuman sesi pembuatan aplikasi mobile masyarakat **SKKW — Sistem Keamanan dan Kewaspadaan Wilayah, Kecamatan Ngemplak, Boyolali**, beserta tanya-jawab soal login, koneksi server, dan konsep backend.

- Project Flutter: `D:\mobile\skkw-login-demo\apk_warga`
- Backend Laravel: `C:\Aplikasi_SKKW\skkw-ngemplak`
- Paket perubahan backend: `D:\mobile\skkw-login-demo` (`app`, `bootstrap`, `database`, `routes`)

---

## Daftar Isi

1. [Aplikasi yang dibuat](#1-aplikasi-yang-dibuat)
2. [Cara login](#2-cara-login)
3. [Error: "The system cannot find the file specified"](#3-error-the-system-cannot-find-the-file-specified)
4. [Error: "Tidak dapat terhubung ke server"](#4-error-tidak-dapat-terhubung-ke-server)
5. [Error: disk C penuh saat compile](#5-error-disk-c-penuh-saat-compile)
6. [Kenapa harus menjalankan 2 program?](#6-kenapa-harus-menjalankan-2-program)
7. [Kenapa Laravel bisa jadi server aplikasi mobile?](#7-kenapa-laravel-bisa-jadi-server-aplikasi-mobile)
8. [Versi santai (bahasa Gen Z)](#8-versi-santai-bahasa-gen-z)

---

## 1. Aplikasi yang dibuat

Status: `flutter analyze` bersih, 3 unit test lolos. Build APK belum bisa dilakukan karena Android SDK belum terpasang di laptop.

### Paket

`dio`, `flutter_secure_storage`, `google_fonts`, `flutter_map`, `latlong2`, `geolocator`, `url_launcher`, `intl` (`^0.20.2`, mengikuti versi yang dikunci `flutter_localizations`), `flutter_localizations`.

### Struktur

```
lib/
├── main.dart                  # rute, tema, locale id_ID, redirect ke Masuk saat 401
├── core/
│   ├── config.dart            # base URL (otomatis per platform)
│   ├── theme.dart             # SkkwColors, skala RSI, ThemeData
│   ├── api_client.dart        # Dio + token Bearer + pesan error
│   └── utils.dart             # telepon 112, Google Maps, GPS, format tanggal
├── models/                    # user, region, report
├── services/                  # auth, map, report, sos (+ survei)
├── widgets/                   # pill RSI/status, logo, empty/error view
└── screens/
    ├── splash_screen.dart           # cek token → /v1/me → Beranda / Masuk
    ├── login_screen.dart            # 01 Masuk
    ├── daftar_screen.dart           # Daftar akun warga → POST /api/v1/register (langsung masuk)
    ├── home_shell.dart              # navigasi bawah 5 item, SOS merah di tengah
    ├── beranda_screen.dart          # 03 Beranda
    ├── notifikasi_screen.dart       # 04 Notifikasi
    ├── profil_screen.dart           # 05 Profil
    ├── survei_screen.dart           # survei kepuasan
    ├── buat_laporan_screen.dart     # 06 Buat Laporan
    ├── laporan_terkirim_screen.dart # 07 Laporan Terkirim
    ├── status_laporan_screen.dart   # 08 Status Laporan
    ├── peta_screen.dart             # 09 Peta Risiko
    ├── sos_konfirmasi_screen.dart   # 10 Konfirmasi SOS (hitung mundur 3 detik)
    └── sos_aktif_screen.dart        # 11 SOS Aktif
```

Android (`AndroidManifest.xml`): izin `INTERNET` dan lokasi, `usesCleartextTraffic="true"` (khusus pengembangan), `<queries>` untuk `tel:` dan `https`.

### Solusi sementara (endpoint v1 belum ada di backend)

| Fitur | Cara sementara | Endpoint yang dibutuhkan |
|---|---|---|
| Laporan Saya | Kode lacak disimpan di HP, status diambil via `/public/laporan/lacak/{kode}` | `GET /api/v1/laporan/saya` |
| Urgensi laporan | Disisipkan di awal kronologi: `[Urgensi: Darurat] …` | Kolom `urgency` |
| Notifikasi | Disusun dari RSI desa user + status laporan saya. Ambang peringatan = 65 (`kAmbangPeringatan` di `beranda_screen.dart`) | `GET /api/v1/notifikasi` |
| Status petugas di SOS Aktif | Masih statis | `GET /api/v1/sos/{code}` |
| Foto bukti | **Sudah ada.** Maks. 5 foto (kamera/galeri, `image_picker`), dikirim sebagai `photos[]` multipart ke `POST /public/laporan` | — (perlu `php artisan storage:link` agar foto bisa dibuka di web admin) |

---

## 2. Cara login

### Siapkan backend (sekali saja)

Di `C:\Aplikasi_SKKW\skkw-ngemplak`, dengan MySQL menyala:

```
php artisan install:api                     (jika ditanya "run pending migrations?" jawab no)
xcopy D:\mobile\skkw-login-demo\app .\app /E /Y
xcopy D:\mobile\skkw-login-demo\bootstrap .\bootstrap /E /Y
xcopy D:\mobile\skkw-login-demo\database .\database /E /Y
xcopy D:\mobile\skkw-login-demo\routes .\routes /E /Y
php artisan migrate
php artisan db:seed --class=MasyarakatDemoSeeder
```

### Setiap kali mau mencoba

1. Nyalakan MySQL (XAMPP/Laragon).
2. **Terminal 1** (biarkan terbuka):
   ```
   cd C:\Aplikasi_SKKW\skkw-ngemplak
   php artisan serve --host=0.0.0.0 --port=8000
   ```
   Cek di browser: `http://localhost:8000/api/public/peta` harus menampilkan JSON.
3. **Terminal 2**:
   ```
   cd D:\mobile\skkw-login-demo\apk_warga
   flutter run -d chrome
   ```

### Alamat server per platform

`lib/core/config.dart` memilih alamat otomatis:

| Menjalankan di | Alamat | Perintah |
|---|---|---|
| Chrome (web) / Windows | `http://localhost:8000/api` | `flutter run -d chrome` |
| HP asli via kabel USB / emulator Android | `http://127.0.0.1:8000/api` (diteruskan `adb reverse`, otomatis tiap build debug) | `flutter run` |
| HP asli lewat Wi-Fi (tanpa kabel) | IP laptop; Laravel harus `--host=0.0.0.0` | `flutter run --dart-define=API_URL=http://192.168.1.157:8000/api` |

Jika kabel USB dicabut-pasang tanpa build ulang, jalankan lagi `adb reverse tcp:8000 tcp:8000` (atau `flutter run` ulang).

IP laptop dicek dengan `ipconfig` (bagian IPv4 Wi-Fi). Terakhir tercatat: `10.181.229.159`.

### Akun demo (kata sandi: `warga12345`)

| Nama | No. HP | Email | Desa |
|---|---|---|---|
| Rina Kusumawati | 081234560001 | rina@warga.skkw.id | Sobokerto |
| Budi Hartono | 081234560002 | budi@warga.skkw.id | Donohudan |
| Sri Wahyuni | 081234560003 | sri@warga.skkw.id | Ngargorejo |

Warga baru bisa membuat akun sendiri lewat **Daftar sekarang** di layar Masuk (nama, nomor HP, email opsional, desa, kata sandi min. 8 karakter). Nomor HP disimpan dalam format `08…` (`+62`/`62` otomatis diubah), dan login juga menerima kedua format. Batas: 5 pendaftaran per menit.

Setelah login, token tersimpan di perangkat. Aplikasi langsung membuka Beranda sampai pengguna menekan **Keluar** di Profil.

### Arti pesan error

| Pesan | Penyebab |
|---|---|
| "Nomor HP/email atau kata sandi salah" (422) | Data login salah, atau seeder belum dijalankan |
| "Akun ini bukan akun masyarakat" (403) | Memakai akun admin; admin hanya lewat web |
| "Tidak dapat terhubung ke server" | Lihat [bagian 4](#4-error-tidak-dapat-terhubung-ke-server) |
| "Terlalu banyak permintaan" (429) | Batas 10 login per menit; tunggu 1 menit |

---

## 3. Error: "The system cannot find the file specified"

**Gejala:**
```
flutter run --dart-define=API_URL=http://<IP-laptop>:8000/api
The system cannot find the file specified.
```

**Penyebab:** `<IP-laptop>` hanya contoh dan harus diganti. Tanda `<` dibaca Windows sebagai perintah membaca file bernama `IP-laptop`.

**Solusi:** ganti dengan IP asli, misalnya:
```
flutter run --dart-define=API_URL=http://10.181.229.159:8000/api
```

---

## 4. Error: "Tidak dapat terhubung ke server"

Ada beberapa penyebab yang ditemukan:

| Penyebab | Solusi |
|---|---|
| Server Laravel tidak berjalan (port 8000 kosong) | Jalankan `php artisan serve --host=0.0.0.0 --port=8000` dan biarkan terminal terbuka |
| Aplikasi dijalankan di Chrome tapi alamatnya `10.0.2.2` (khusus emulator) | **Sudah diperbaiki** di `config.dart`: web/Windows otomatis memakai `localhost`. Jalankan ulang aplikasi (tekan `q`, lalu `flutter run -d chrome`); hot reload tidak cukup |
| Jaringan Wi-Fi berstatus **Public**, firewall memblokir koneksi dari HP | PowerShell **sebagai Administrator**: `New-NetFirewallRule -DisplayName "Laravel SKKW 8000" -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow -Profile Any` |
| Cloudflare WARP aktif | Matikan sementara |
| Wi-Fi kampus/kantor memblokir koneksi antar perangkat | Pakai hotspot HP, lalu cek ulang IP laptop |
| CORS (terlihat di Console Chrome, F12) | `php artisan config:publish cors`, pastikan `'paths' => ['api/*']` dan `'allowed_origins' => ['*']`, restart server |

**Tes dari HP:** buka `http://10.181.229.159:8000/api/public/peta` di browser HP. Kalau JSON muncul, koneksi sudah benar.

---

## 5. Error: disk C penuh saat compile

**Gejala:**
```
FileSystemException: writeFrom failed, path = 'C:\Users\ADVAN\AppData\Local\Temp\flutter_tools...\app.dill.sources'
(OS Error: There is not enough space on the disk, errno = 112)
Failed to compile application.
```

**Kondisi disk:** C tersisa 78,6 MB dari 150 GB; D tersisa 246 GB dari 324 GB.

**Kenapa terjadi walaupun project di drive D?** Project memang di D, tapi Flutter tetap menulis ke C:

| Yang dipakai | Lokasi |
|---|---|
| Flutter SDK | `C:\Users\ADVAN\flutter` |
| File sementara saat compile (**penyebab error**) | `C:\Users\ADVAN\AppData\Local\Temp` |
| Paket Dart | `C:\Users\ADVAN\AppData\Local\Pub\Cache` |
| Cache Gradle | `C:\Users\ADVAN\.gradle` |

**Solusi — arahkan ke drive D** (jalankan sekali di PowerShell):
```
mkdir D:\temp, D:\pub-cache, D:\gradle -Force
[Environment]::SetEnvironmentVariable("TEMP", "D:\temp", "User")
[Environment]::SetEnvironmentVariable("TMP", "D:\temp", "User")
[Environment]::SetEnvironmentVariable("PUB_CACHE", "D:\pub-cache", "User")
[Environment]::SetEnvironmentVariable("GRADLE_USER_HOME", "D:\gradle", "User")
```
Lalu tutup semua VS Code dan terminal, buka lagi, dan jalankan:
```
cd D:\mobile\skkw-login-demo\apk_warga
flutter pub get
flutter run -d chrome
```

**Mengosongkan drive C** (isinya cache yang bisa dibuat ulang):

| Folder | Ukuran | Perintah |
|---|---|---|
| `.gradle` | 3,0 GB | `Remove-Item $env:USERPROFILE\.gradle -Recurse -Force` |
| Paket conda | 1,7 GB | `conda clean --all -y` |
| Cache npm | 0,7 GB | `npm cache clean --force` |
| Pub cache lama | 0,2 GB | `Remove-Item $env:LOCALAPPDATA\Pub\Cache -Recurse -Force` (setelah `PUB_CACHE` dipindah) |
| Temp | 0,65 GB | Win+R → `%temp%` → hapus semua (lewati yang sedang dipakai) |

Tambahan: jalankan **Disk Cleanup** (`cleanmgr` → *Clean up system files*). Usahakan C punya ruang kosong minimal 5–10 GB. Saat memasang Android SDK, arahkan ke `D:\Android\Sdk`.

Opsional: pindahkan Flutter SDK ke `D:\flutter`, lalu ganti PATH `C:\Users\ADVAN\flutter\bin` menjadi `D:\flutter\bin` dan jalankan `flutter doctor`.

---

## 6. Kenapa harus menjalankan 2 program?

Aplikasi mobile hanya **tampilan (klien)**. Data dan logikanya ada di **backend Laravel (server)**. Aplikasi tidak menyimpan data sendiri, jadi setiap kali butuh sesuatu, ia bertanya ke server.

```
Aplikasi Flutter (HP)  ──minta data──►  Laravel (laptop)  ──►  MySQL
   tampilan saja       ◄──jawaban JSON──   logika & aturan       data
```

| Saat warga… | Aplikasi mengirim ke server | Kalau server mati |
|---|---|---|
| Login | `POST /api/v1/login` | "Tidak dapat terhubung ke server" |
| Membuka Beranda | `GET /api/v1/me` (nama, desa, RSI) | Beranda kosong |
| Membuka Peta | `GET /api/public/peta` (12 desa) | Peta tanpa poligon |
| Menekan SOS | `POST /api/public/sos` | SOS tidak sampai ke petugas |

**Kenapa data tidak di HP saja?**
1. **Web admin dan aplikasi warga harus melihat data yang sama.** Laporan/SOS dari warga harus langsung muncul di dashboard Polsek/Damkar.
2. **Skor RSI dan peringatan dini dihitung di server** dari laporan semua warga.
3. **Keamanan.** Kata sandi dan data warga tidak boleh ada di APK, karena APK bisa dibongkar.
4. **Satu sumber kebenaran.** Status laporan yang diubah admin langsung terlihat sama di semua HP.

Polanya sama dengan WhatsApp, Gojek, atau m-banking. Bedanya, saat pengembangan "pusat data"-nya adalah laptop sendiri.

**Agar nanti cukup membuka aplikasinya saja:** taruh backend di hosting/VPS dengan HTTPS, lalu build:
```
flutter build apk --dart-define=API_URL=https://skkw-ngemplak.domainanda.id/api
```
Saat demo/sidang, laptop tidak perlu menyala.

---

## 7. Kenapa Laravel bisa jadi server aplikasi mobile?

Aplikasi mobile dan Laravel **sama-sama berbicara lewat HTTP**. Laravel tidak peduli yang bertanya itu Chrome, Flutter, atau `curl`. Bedanya hanya bentuk jawaban:

| Yang meminta | Laravel menjawab dengan | Contoh |
|---|---|---|
| Browser (web admin) | **HTML** (halaman siap tampil) | Dashboard Blade + Leaflet |
| Aplikasi Flutter | **JSON** (data mentah) | `{"token": "...", "user": {...}}` |

Flutter punya tampilan sendiri (widget), jadi hanya butuh datanya.

### Bagian Laravel yang membuatnya bisa

1. **`routes/api.php`** — pintu khusus aplikasi. `web.php` untuk browser (session, HTML); `api.php` untuk aplikasi (tanpa session, JSON, awalan `/api`).
   ```php
   Route::post('/v1/login', [AuthController::class, 'login']);
   Route::get('/public/peta', [PublicApiController::class, 'peta']);
   ```
2. **Controller mengembalikan JSON**, bukan `view()`:
   ```php
   return response()->json(['token' => $token, 'user' => $this->payload($user)]);
   ```
3. **Laravel Sanctum — login dengan token.**
   1. Flutter mengirim nomor HP + kata sandi ke `/v1/login`.
   2. Laravel mencocokkan ke tabel `users`, lalu membuat token (tabel `personal_access_tokens`).
   3. Flutter menyimpan token di `flutter_secure_storage`.
   4. Setiap permintaan berikutnya membawa `Authorization: Bearer <token>`.
   5. Middleware `auth:sanctum` mengenali pemilik token.
4. **Eloquent ORM** — hanya Laravel yang menyentuh MySQL:
   ```php
   $user = User::where('phone', '081234560001')->first();
   ```
5. **Validasi, rate limit, role** — `validate()` (422), `throttle:10,1` (maks. 10/menit), `role:masyarakat` (admin tidak bisa login di aplikasi warga).

### Alur saat menekan "Masuk"

```
Flutter                          Laravel                             MySQL
  │ POST /api/v1/login              │                                  │
  │ {login, password} ───────────► routes/api.php → AuthController     │
  │                                 │ validate()                       │
  │                                 │ User::where(...) ───────────────►│
  │                                 │ ◄──────────────── data user      │
  │                                 │ Hash::check(password)            │
  │                                 │ createToken() (Sanctum) ────────►│
  │ ◄──────────── JSON {token, user}│                                  │
  │ simpan token, buka Beranda      │                                  │
```

**Kesimpulan:** dengan `api.php`, respons JSON, dan Sanctum, satu backend Laravel melayani dua klien sekaligus (web admin dan aplikasi warga) dengan database yang sama.

---

## 8. Versi santai (bahasa Gen Z)

### Intinya
Aplikasi Flutter = **pelanggan restoran**, Laravel = **dapurnya**. Pelanggan nggak masak sendiri, cukup pesan lewat pelayan. "Pesan lewat pelayan" itu namanya **HTTP**. Laravel ngerti HTTP, Flutter juga. Satu bahasa, jadi nyambung.

### Web admin vs aplikasi

| Yang pesan | Dikasih apa | Analogi |
|---|---|---|
| Browser | **HTML** | Makanan udah di-plating cantik, tinggal makan |
| Flutter | **JSON** | Bahan doang, Flutter yang plating sendiri pakai widget |

### Bagian-bagiannya
1. **`routes/api.php` = menu khusus aplikasi** 📋 — Flutter nembak `/api/v1/login`, Laravel langsung tahu ke `AuthController`.
2. **Controller = chef** 👨‍🍳 — buat mobile, chef ngasih `response()->json(...)`. Kelar.
3. **Sanctum = gelang tiket konser** 🎫 — login pertama tunjukin KTP (HP + password), dikasih gelang (token), disimpan di HP. Mau masuk area mana pun tinggal tunjukin gelang. Logout = gelang digunting ✂️
4. **Eloquent = asisten gudang** 📦 — MySQL itu gudang. Flutter **nggak boleh** masuk langsung. Kalau password database ada di APK, orang bongkar APK langsung bisa ambil semua data warga. Serem 💀
5. **Satpam** 🛡️ — `validate()` nolak data nggak lengkap (422), `throttle:10,1` nyuruh chill kalau spam, `role:masyarakat` nolak akun admin (403).

### Alurnya pas pencet "Masuk"
1. Flutter: "Bang, ini nomor HP sama password aku" → `POST /api/v1/login`
2. Laravel: cek ke gudang MySQL, cocokin password ✅
3. Laravel: "Valid. Nih gelangmu" → JSON `{token, user}`
4. Flutter: simpan token, buka Beranda. Halo, Rina 👋

### Kenapa keren
**Satu dapur, dua pelanggan.** Web admin (Polsek/Damkar) dan aplikasi warga ambil data dari Laravel + MySQL yang sama. Warga kirim SOS dari HP, detik itu juga muncul di dashboard admin.

**TL;DR:** Laravel bisa jadi server mobile karena ngomong pakai HTTP, bisa jawab pakai JSON, punya Sanctum buat login token, dan jadi satu-satunya yang boleh akses database. Flutter tinggal pesan, Laravel yang masak. 🍳📱
