# Riwayat Perubahan — Aplikasi Warga SKKW

Catatan perubahan aplikasi Flutter `apk_warga`. Perubahan terbaru ada di bagian paling atas.

---

## [Belum dirilis] — 19 November 2026

### Ringkasan

Fitur **SOS darurat dihapus** dari aplikasi warga. Untuk keadaan darurat, warga diarahkan menelepon **112** (pintasan "Telepon 112" di Beranda tetap ada). Pengiriman survei kepuasan dipindah ke service tersendiri.

### Dihapus

| File / bagian | Keterangan |
|---|---|
| `lib/screens/sos_konfirmasi_screen.dart` | Layar konfirmasi SOS (hitung mundur 3 detik, pilih jenis SOS) |
| `lib/screens/sos_aktif_screen.dart` | Layar SOS aktif (stopwatch, lokasi, langkah respons) |
| `lib/services/sos_service.dart` | `SosService.send()` → `POST /public/sos` |
| `JenisSos` di `lib/models/report.dart` | Daftar jenis SOS: Kejahatan, Kebakaran, Medis, Bencana |
| `_SosCard` di `lib/screens/beranda_screen.dart` | Kartu merah "Butuh bantuan darurat?" di Beranda |
| Tab SOS di `lib/screens/home_shell.dart` | Kapsul merah "SOS" di tengah navigasi bawah |

### Ditambahkan

| File | Keterangan |
|---|---|
| `lib/services/survei_service.dart` | `SurveiService.sendSurvey()` → `POST /public/survei`. Isinya dipindah dari `SosService` tanpa perubahan perilaku |

### Diubah

| File | Perubahan |
|---|---|
| `lib/screens/home_shell.dart` | Navigasi bawah dari 5 item menjadi **4 item**: Beranda · Peta · Laporan · Profil. Indeks tab Laporan berubah dari `3` menjadi `2` |
| `lib/screens/beranda_screen.dart` | Kartu SOS dihapus. Pintasan "Status Laporan" kini membuka tab indeks `2` |
| `lib/screens/survei_screen.dart` | Memakai `SurveiService` menggantikan `SosService` |
| `lib/screens/buat_laporan_screen.dart` | Catatan bawah form: "Untuk keadaan darurat yang mengancam nyawa, segera telepon 112." |
| `lib/screens/daftar_screen.dart` | Deskripsi: "Buat akun untuk mengirim laporan dan memantau status laporan Anda." |
| `lib/screens/profil_screen.dart` | Subjudul akses lokasi: "Dibutuhkan untuk laporan" |
| `README.md` | Daftar fitur, struktur, dan endpoint disesuaikan (tanpa SOS) |

### Endpoint

| Method | Endpoint | Status |
|---|---|---|
| POST | `/public/sos` | Tidak dipakai lagi oleh aplikasi |
| POST | `/public/survei` | Tetap dipakai, kini lewat `survei_service.dart` |

Backend Laravel tidak diubah. Endpoint `/public/sos` dan data `darurat.sos` di `/public/peta` masih ada di server. Peta warga tetap menampilkan jumlah SOS aktif bila backend mengirimkannya.

### Dokumen yang belum diperbarui

Dokumen berikut masih menyebut fitur SOS dan perlu disesuaikan:

- [CATATAN_PENGEMBANGAN.md](CATATAN_PENGEMBANGAN.md): struktur folder, tabel solusi sementara, bagian 6 dan 8.
- [docs/PENJELASAN_SISTEM.md](docs/PENJELASAN_SISTEM.md): bagian 15 (`sos_service.dart`), 27–28 (layar SOS), dan tabel fitur.
- [docs/ALUR_LENGKAP_DAN_PENJELASAN_KODE.md](docs/ALUR_LENGKAP_DAN_PENJELASAN_KODE.md): D.5, E.12, E.23–E.24, dan diagram navigasi.

### Verifikasi

```
flutter analyze
flutter test
```

---

## 4 November 2026 — `b9e7c692`

Pembaruan project tanpa folder Android SDK.

## Awal — `c016065b`

Commit pertama: struktur `lib/` lengkap (core, models, services, widgets, layar), login Sanctum, laporan dengan foto, peta risiko, notifikasi, profil, survei, dan SOS.
