import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/region.dart';
import '../models/report.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import 'laporan_terkirim_screen.dart';

class BuatLaporanScreen extends StatefulWidget {
  const BuatLaporanScreen({super.key});
  @override
  State<BuatLaporanScreen> createState() => _BuatLaporanScreenState();
}

class _BuatLaporanScreenState extends State<BuatLaporanScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _alamat = TextEditingController();

  static const _urgensi = ['Darurat', 'Normal'];

  List<Region> _regions = [];
  String? _loadError;
  JenisLaporan? _jenis;
  String _urgency = 'Normal';
  // Jawaban "Apakah Anda berada di wilayah Ngemplak?". Ya = pakai GPS, Tidak = alamat manual + desa.
  bool _diWilayahNgemplak = true;
  int? _regionId;
  bool _anonim = false;
  double? _lat;
  double? _lng;
  bool _locating = false;
  bool _sending = false;

  // Batas mengikuti validasi backend: photos max:5, photos.* max:4096 KB
  static const _maxFoto = 5;
  static const _maxBytes = 4 * 1024 * 1024;
  final _picker = ImagePicker();
  final List<({XFile file, Uint8List bytes})> _photos = [];

  @override
  void initState() {
    super.initState();
    _loadRegions();
    _getLocation();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _loadRegions() async {
    setState(() => _loadError = null);
    try {
      final data = await MapService.instance.load();
      if (!mounted) return;
      // Tidak memakai desa tempat tinggal: lokasi kejadian bisa berbeda dari rumah pelapor
      setState(() => _regions = data.regions);
    } catch (e) {
      if (mounted) setState(() => _loadError = ApiClient.errorMessage(e));
    }
  }

  Future<void> _getLocation() async {
    setState(() => _locating = true);
    try {
      // Jangan pakai posisi lama: bisa tertinggal dari lokasi sebelumnya dan salah wilayah
      final p = await ambilLokasi(izinkanPosisiTerakhir: false);
      if (!mounted) return;
      setState(() {
        _lat = p.latitude;
        _lng = p.longitude;
      });
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pilihSumberFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: SkkwColors.navy500),
            title: const Text('Ambil dari kamera', style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: SkkwColors.navy500),
            title: const Text('Pilih dari galeri', style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source != null) await _ambilFoto(source);
  }

  Future<void> _ambilFoto(ImageSource source) async {
    final sisa = _maxFoto - _photos.length;
    if (sisa <= 0) return;
    try {
      // Diperkecil agar upload ringan dan lolos batas 4 MB
      final List<XFile> files;
      if (source == ImageSource.gallery && sisa > 1) {
        files = await _picker.pickMultiImage(limit: sisa, maxWidth: 1920, maxHeight: 1920, imageQuality: 80);
      } else {
        final f = await _picker.pickImage(source: source, maxWidth: 1920, maxHeight: 1920, imageQuality: 80);
        files = [?f];
      }

      final baru = <({XFile file, Uint8List bytes})>[];
      var terlaluBesar = 0;
      for (final f in files.take(sisa)) {
        final bytes = await f.readAsBytes();
        if (bytes.length > _maxBytes) {
          terlaluBesar++;
        } else {
          baru.add((file: f, bytes: bytes));
        }
      }
      if (!mounted) return;
      setState(() => _photos.addAll(baru));
      if (terlaluBesar > 0) {
        showSnack(context, '$terlaluBesar foto dilewati karena lebih dari 4 MB.', error: true);
      } else if (files.length > sisa) {
        showSnack(context, 'Maksimal $_maxFoto foto per laporan.', error: true);
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal mengambil foto. Periksa izin kamera/galeri.', error: true);
    }
  }

  Future<void> _submit() async {
    if (_jenis == null) {
      showSnack(context, 'Pilih jenis kejadian terlebih dahulu.', error: true);
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_diWilayahNgemplak && _lat == null) {
      showSnack(context, 'Lokasi GPS belum didapat. Ambil ulang lokasi atau pilih "Tidak".', error: true);
      return;
    }
    // Cek awal di aplikasi agar pelapor tahu lebih cepat; server tetap memvalidasi ulang
    if (_diWilayahNgemplak && _regions.isNotEmpty) {
      final titik = LatLng(_lat!, _lng!);
      final didalam = _regions.any((r) => titikDalamPoligon(titik, r.boundary));
      if (!didalam) {
        showSnack(
          context,
          'GPS menunjukkan ${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)} di luar Kecamatan Ngemplak. '
          'Ambil ulang lokasi di tempat terbuka, atau pilih "Tidak" jika memang di luar wilayah.',
          error: true,
        );
        return;
      }
    }
    FocusScope.of(context).unfocus();

    // Di luar Ngemplak: desa dipilih manual. Di dalam Ngemplak: desa ditentukan server dari GPS.
    final region = _diWilayahNgemplak ? null : _regions.firstWhere((r) => r.id == _regionId);
    final regionName = region?.name ?? 'Kecamatan Ngemplak';
    final user = AuthService.instance.user.value;
    // Backend belum punya kolom urgensi → sementara disisipkan di awal kronologi
    final body = '[Urgensi: $_urgency] ${_body.text.trim()}';

    setState(() => _sending = true);
    try {
      final code = await ReportService.instance.submit(
        regionId: region?.id,
        regionName: regionName,
        title: _title.text.trim(),
        body: body.length > 2000 ? body.substring(0, 2000) : body,
        category: _jenis!.value,
        diWilayahNgemplak: _diWilayahNgemplak,
        address: _diWilayahNgemplak ? null : _alamat.text.trim(),
        reporterName: _anonim ? null : user?.name,
        latitude: _diWilayahNgemplak ? _lat : null,
        longitude: _diWilayahNgemplak ? _lng : null,
        photos: [for (final p in _photos) p.file],
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => LaporanTerkirimScreen(
          code: code,
          title: _title.text.trim(),
          jenis: _jenis!.label,
          regionName: regionName,
          urgency: _urgency,
        ),
      ));
    } catch (e) {
      if (mounted) showSnack(context, ApiClient.errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Laporan')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            const SectionLabel('Jenis kejadian'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.6,
              children: [
                for (final j in JenisLaporan.all)
                  _SelectTile(
                    icon: j.icon,
                    label: j.label,
                    selected: _jenis == j,
                    onTap: () => setState(() => _jenis = j),
                  ),
              ],
            ),
            const SectionLabel('Tingkat urgensi'),
            Wrap(spacing: 8, children: [
              for (final u in _urgensi)
                ChoiceChip(
                  label: Text(u),
                  selected: _urgency == u,
                  onSelected: (_) => setState(() => _urgency = u),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _urgency == u ? SkkwColors.navy700 : SkkwColors.inkMuted,
                  ),
                ),
            ]),
            const SectionLabel('Detail laporan'),
            TextFormField(
              controller: _title,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Judul singkat', hintText: 'Mis. Pencurian motor di depan pasar'),
              validator: (v) => (v == null || v.trim().length < 5) ? 'Judul minimal 5 karakter' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _body,
              maxLength: 1950,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Kronologi',
                hintText: 'Ceritakan apa yang terjadi, kapan, dan siapa yang terlibat',
                alignLabelWithHint: true,
              ),
              validator: (v) => (v == null || v.trim().length < 10) ? 'Kronologi minimal 10 karakter' : null,
            ),
            SectionLabel('Foto bukti (opsional, ${_photos.length}/$_maxFoto)'),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    _FotoThumb(
                      bytes: _photos[i].bytes,
                      onRemove: _sending ? null : () => setState(() => _photos.removeAt(i)),
                    ),
                  if (_photos.length < _maxFoto)
                    _TambahFotoTile(onTap: _sending ? null : _pilihSumberFoto),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Foto membantu petugas memverifikasi laporan. Format JPG/PNG/WEBP, maks. 4 MB per foto.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SectionLabel('Lokasi kejadian'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Apakah Anda berada di wilayah Ngemplak?', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    for (final pilihan in const [true, false])
                      ChoiceChip(
                        label: Text(pilihan ? 'Ya' : 'Tidak'),
                        selected: _diWilayahNgemplak == pilihan,
                        onSelected: _sending ? null : (_) => setState(() => _diWilayahNgemplak = pilihan),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _diWilayahNgemplak == pilihan ? SkkwColors.navy700 : SkkwColors.inkMuted,
                        ),
                      ),
                  ]),
                  const SizedBox(height: 16),
                  if (_diWilayahNgemplak) ...[
                    Row(children: [
                      const Icon(Icons.my_location, color: SkkwColors.navy500),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Lokasi saat ini', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                          _locating
                              ? Text('Mengambil lokasi…', style: Theme.of(context).textTheme.bodySmall)
                              : _lat == null
                                  ? Text('Lokasi belum didapat', style: Theme.of(context).textTheme.bodySmall)
                                  : Text('${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)}', style: monoStyle(size: 12)),
                        ]),
                      ),
                    ]),
                    if (!_locating && _lat == null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _getLocation,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Ambil ulang lokasi'),
                        ),
                      ),
                  ] else ...[
                    TextFormField(
                      controller: _alamat,
                      maxLength: 255,
                      minLines: 2,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Alamat lokasi kejadian',
                        hintText: 'Mis. Dukuh Krajan RT 02/RW 05, dekat balai desa',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => (v == null || v.trim().length < 10) ? 'Alamat minimal 10 karakter' : null,
                    ),
                    const SizedBox(height: 12),
                    if (_loadError != null)
                      ErrorView(message: _loadError!, onRetry: _loadRegions)
                    else
                      DropdownButtonFormField<int>(
                        initialValue: _regionId,
                        key: ValueKey('region-${_regions.length}-$_regionId'),
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Desa lokasi kejadian'),
                        hint: Text(_regions.isEmpty ? 'Memuat daftar desa…' : 'Pilih desa'),
                        items: [
                          for (final r in _regions) DropdownMenuItem(value: r.id, child: Text(r.name)),
                        ],
                        onChanged: (v) => setState(() => _regionId = v),
                        validator: (v) => v == null ? 'Pilih desa lokasi kejadian' : null,
                      ),
                  ],
                ]),
              ),
            ),
            const SectionLabel('Identitas'),
            Card(
              child: Column(children: [
                SwitchListTile(
                  value: _anonim,
                  onChanged: (v) => setState(() => _anonim = v),
                  secondary: const Icon(Icons.visibility_off_outlined, color: SkkwColors.navy500),
                  title: const Text('Kirim sebagai anonim', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Nama Anda tidak ditampilkan ke petugas'),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _sending || (!_diWilayahNgemplak && _regions.isEmpty) ? null : _submit,
              child: _sending
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('Kirim Laporan'),
            ),
            const SizedBox(height: 8),
            Text(
              'Untuk keadaan darurat yang mengancam nyawa, segera telepon 112.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _FotoThumb extends StatelessWidget {
  const _FotoThumb({required this.bytes, required this.onRemove});
  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(bytes, width: 96, height: 96, fit: BoxFit.cover, cacheWidth: 288),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _TambahFotoTile extends StatelessWidget {
  const _TambahFotoTile({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SkkwColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SkkwColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: const SizedBox(
          width: 96,
          height: 96,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add_a_photo_outlined, color: SkkwColors.navy500),
            SizedBox(height: 6),
            Text('Tambah foto',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: SkkwColors.navy700)),
          ]),
        ),
      ),
    );
  }
}

class _SelectTile extends StatelessWidget {
  const _SelectTile({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SkkwColors.navy100 : SkkwColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? SkkwColors.navy700 : SkkwColors.line, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Icon(icon, color: selected ? SkkwColors.navy700 : SkkwColors.inkMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: selected ? SkkwColors.navy700 : SkkwColors.ink,
                  )),
            ),
          ]),
        ),
      ),
    );
  }
}
