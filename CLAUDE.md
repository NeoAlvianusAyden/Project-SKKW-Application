# Aturan Design System — Aplikasi Warga SKKW (Flutter)

Aturan ini dipakai saat menerjemahkan desain Figma menjadi kode Flutter di proyek ini. Tujuannya agar hasil implementasi memakai token dan komponen yang sudah ada, bukan nilai baru yang ditulis langsung.

## 1. Lokasi & struktur

| Yang dicari | Lokasi |
|---|---|
| Token warna, tipografi, `ThemeData` | `lib/core/theme.dart` (`SkkwColors`, `buildSkkwTheme()`, `monoStyle()`) |
| Komponen UI bersama | `lib/widgets/common.dart` (`Pill`, `RiskPill`, `StatusPill`, `SectionLabel`, `ErrorView`, `EmptyView`, `IconBox`) |
| Logo | `lib/widgets/brand.dart` (`BrandMark`) |
| Warna status laporan & ikon jenis laporan | `lib/models/report.dart` (`ReportStatus`, `JenisLaporan`) |
| Helper UI (snackbar, tanggal, telepon 112) | `lib/core/utils.dart` (`showSnack`, `formatTanggal`, `waktuRelatif`, `telepon112`) |
| Layar | `lib/screens/<nama>_screen.dart`, satu layar per file |

- Komponen yang dipakai di dua layar atau lebih masuk ke `lib/widgets/`. Komponen yang hanya dipakai di satu layar ditulis sebagai kelas privat (`_NamaWidget`) di file layar tersebut, contohnya `_SelectTile` dan `_FotoThumb` di `buat_laporan_screen.dart`.
- Tidak ada folder `assets/`. Ikon memakai **Material Icons** (`Icons.*`), sedangkan font diambil dari paket `google_fonts`.

## 2. Token warna (`SkkwColors`)

**Jangan menulis `Color(0xFF…)` baru di layar.** Petakan setiap warna dari Figma ke token yang paling dekat:

| Token | Hex | Dipakai untuk |
|---|---|---|
| `navy900` | `#0B2240` | Latar AppBar, header layar Masuk/Daftar |
| `navy700` | `#16396B` | Warna utama: tombol, border saat fokus, teks terpilih |
| `navy500` | `#2F5E9E` | Ikon sekunder (`secondary` di ListTile) |
| `navy100` | `#E4ECF6` | Latar terpilih: chip, tile, indikator navigasi, `IconBox` |
| `amber500` | `#F5A524` | Aksen merek (latar `BrandMark`) |
| `amber100` | `#FEF3DC` | Latar aksen lembut |
| `sos` | `#B42318` | SOS, darurat, border error |
| `ink` | `#0E1A2B` | Teks utama |
| `inkMuted` | `#526073` | Teks sekunder, ikon tidak aktif |
| `line` | `#D9E0E8` | Border kartu, input, dan pembatas |
| `ground` | `#F3F5F8` | Latar `Scaffold` |
| `surface` | `#FFFFFF` | Kartu, input, bottom sheet |

**Skala risiko (RSI)** jangan ditulis manual. Pakai `SkkwColors.riskColor(score)`, `riskLabel(score)`, `riskPill(score)`, atau langsung `RiskPill(score: …)`. Ambangnya: ≥85 Kritis, ≥65 Tinggi, ≥40 Sedang, sisanya Aman.

**Status laporan** dipetakan lewat `ReportStatus.from(status)` atau `StatusPill(status: …)`.

Kotak pesan error dalam form memakai pola latar `#FDE7E5`, ikon/teks `#8E1B12`, dan radius 12. Contohnya ada di `login_screen.dart` dan `daftar_screen.dart`; salin pola itu, jangan membuat varian baru.

## 3. Tipografi

- Font utama **Plus Jakarta Sans**, diatur di `buildSkkwTheme()`. Selalu ambil gaya teks dari `Theme.of(context).textTheme`, bukan `TextStyle(fontSize: …)` baru.
- Angka, koordinat, dan kode lacak memakai `monoStyle()` (JetBrains Mono).

| Gaya Figma | Pakai |
|---|---|
| Judul besar (28 / ExtraBold) | `textTheme.headlineMedium` |
| Judul kartu (20 / Bold) | `textTheme.titleLarge` |
| Subjudul (16 / Bold) | `textTheme.titleMedium` |
| Isi (15 / Medium) | `textTheme.bodyMedium` / `bodyLarge` |
| Keterangan (13 / Medium, abu) | `textTheme.bodySmall` |
| Label bagian KAPITAL (11 / Bold, spasi 0.8) | `SectionLabel('…')` |

## 4. Bentuk, jarak, dan elevasi

- **Radius:** input dan tombol 14; kartu 16; chip, `IconBox`, dan pesan error 12; tile pilihan 14; pill 999; sheet bagian bawah layar Masuk 24 (hanya sudut atas).
- **Elevasi selalu 0.** Kedalaman ditunjukkan dengan border `SkkwColors.line` (1–1.5 px), bukan bayangan.
- **Jarak:** padding layar horizontal 16 (20–24 di layar Masuk/Daftar), jarak antar-field 8–16, jarak antar-bagian lewat `SectionLabel` (atas 24, bawah 12). Pakai kelipatan 4.
- Tinggi minimum tombol 52, sudah diatur oleh tema.

## 5. Komponen: pakai yang sudah ada

| Elemen di Figma | Implementasi |
|---|---|
| Tombol utama | `ElevatedButton` tanpa `style` tambahan |
| Tombol sekunder | `OutlinedButton`; untuk aksi darurat, override `foregroundColor` dan `side` ke `SkkwColors.sos` |
| Field input | `TextFormField` + `InputDecoration(labelText:, prefixIcon:)`; border dan warna isi sudah dari tema |
| Kartu | `Card`, sudah memakai border `line` dan radius 16 |
| Pilihan tunggal berbentuk chip | `ChoiceChip` |
| Badge status / risiko | `StatusPill` / `RiskPill` / `Pill` |
| Judul bagian | `SectionLabel` |
| Ikon dalam kotak | `IconBox` |
| Status kosong / gagal | `EmptyView` / `ErrorView(onRetry:)` |
| Notifikasi singkat | `showSnack(context, msg, error: true/false)` |
| Logo | `BrandMark(size: …)` |
| Indikator memuat di dalam tombol | `SizedBox(22×22)` + `CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)` |

Komponen baru hanya dibuat kalau tidak ada padanan di atas, dan harus dibangun dari token `SkkwColors` serta `textTheme`.

## 6. Ikon

- Pakai `Icons.*` dari Material. Untuk ikon garis gunakan varian `_outlined`; varian terisi dipakai untuk `selectedIcon` di navigasi.
- Ikon yang diekspor dari Figma tidak perlu di-download; cari padanannya di Material Icons. Kalau benar-benar tidak ada, tambahkan SVG ke `assets/icons/`, daftarkan di `pubspec.yaml`, lalu konfirmasi dulu ke pengguna sebelum menambah paket seperti `flutter_svg`.

## 7. Bahasa & aksesibilitas

- Semua teks UI dalam **Bahasa Indonesia** dengan ejaan baku (contoh: "Kirim Laporan", "Coba lagi"). Locale aplikasi `id_ID`.
- Berikan `tooltip` pada `IconButton`. Target sentuh minimal 48×48.
- Kontras teks di atas `navy900` memakai putih; teks sekunder memakai `Colors.white.withValues(alpha: 0.72)`.

## 8. Alur Figma → kode

1. Ambil konteks dan screenshot node Figma (`get_design_context`, `get_screenshot`).
2. Petakan setiap warna, gaya teks, dan komponen ke tabel di bagian 2–5. Jangan menyalin nilai mentah dari Figma.
3. Simpan layar di `lib/screens/`; daftarkan route di `lib/main.dart` hanya untuk layar tingkat atas (`/`, `/login`, `/home`). Layar lain dibuka dengan `Navigator.push(MaterialPageRoute(...))`.
4. Panggilan API lewat service di `lib/services/`, dan pesan error lewat `ApiClient.errorMessage(e)`.
5. Verifikasi dengan `flutter analyze` (harus bersih) dan `flutter test`.
