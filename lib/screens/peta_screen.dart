import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/kerawanan.dart';
import '../models/region.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import '../widgets/common.dart';
import '../widgets/kerawanan_widgets.dart';

/// Peta Kerawanan Wilayah: choropleth per desa dari hasil analisis backend SKKW Admin.
/// [fullscreen] membuka peta tanpa AppBar; data diambil dari cache [MapService].
class PetaScreen extends StatefulWidget {
  const PetaScreen({super.key, this.fullscreen = false, this.jenisAwal = JenisKerawanan.banjir});
  final bool fullscreen;
  final JenisKerawanan jenisAwal;
  @override
  State<PetaScreen> createState() => _PetaScreenState();
}

class _PetaScreenState extends State<PetaScreen> {
  final _map = MapController();
  MapData? _geo;
  KerawananData? _ker;
  String? _geoError; // batas desa gagal dimuat: peta tidak bisa digambar
  String? _kerError; // analisis gagal dimuat: peta tetap tampil, polygon abu-abu
  bool _loading = true;
  bool _showLandmarks = true;
  late JenisKerawanan _jenis = widget.jenisAwal;

  static const _ngemplak = LatLng(-7.549, 110.852);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() => _loading = true);
    String? geoError;
    String? kerError;
    MapData? geo = _geo;
    KerawananData? ker = _ker;
    await Future.wait([
      () async {
        try {
          geo = await MapService.instance.load(refresh: refresh);
        } catch (e) {
          geoError = ApiClient.errorMessage(e);
        }
      }(),
      () async {
        try {
          ker = await MapService.instance.loadKerawanan(refresh: refresh);
        } catch (e) {
          kerError = ApiClient.errorMessage(e);
        }
      }(),
    ]);
    if (!mounted) return;
    setState(() {
      _geo = geo;
      _ker = ker;
      _geoError = geoError;
      _kerError = kerError;
      _loading = false;
    });
  }

  Future<void> _myLocation() async {
    try {
      final p = await ambilLokasi();
      _map.move(LatLng(p.latitude, p.longitude), 15);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    }
  }

  void _toggleFullscreen() {
    if (widget.fullscreen) {
      Navigator.of(context).pop(_jenis);
      return;
    }
    Navigator.of(context)
        .push<JenisKerawanan>(MaterialPageRoute(builder: (_) => PetaScreen(fullscreen: true, jenisAwal: _jenis)))
        .then((j) {
      if (j != null && mounted) setState(() => _jenis = j);
    });
  }

  KerawananJenis? get _hasil => _ker?.jenis[_jenis];

  void _openRegion(Region r) {
    _map.move(r.center, 14);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: SkkwColors.surface,
      builder: (_) => _DesaSheet(
        region: r,
        jenis: _jenis,
        desa: _hasil?.desaById[r.id],
        hasil: _hasil,
        diperbarui: _ker?.diperbaruiPada,
        errorMessage: _kerError,
      ),
    );
  }

  void _onMapTap(LatLng p) {
    final geo = _geo;
    if (geo == null) return;
    for (final r in geo.regions) {
      if (r.boundary.length >= 3 && titikDalamPoligon(p, r.boundary)) {
        _openRegion(r);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.fullscreen
          ? null
          : AppBar(
              title: const Text('Peta Kerawanan'),
              actions: [
                IconButton(
                  tooltip: _showLandmarks ? 'Sembunyikan fasilitas' : 'Tampilkan fasilitas',
                  onPressed: () => setState(() => _showLandmarks = !_showLandmarks),
                  icon: Icon(_showLandmarks ? Icons.layers : Icons.layers_outlined),
                ),
                IconButton(tooltip: 'Muat ulang', onPressed: _loading ? null : () => _load(refresh: true), icon: const Icon(Icons.refresh)),
                IconButton(tooltip: 'Layar penuh', onPressed: _toggleFullscreen, icon: const Icon(Icons.fullscreen)),
              ],
            ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final geo = _geo;
    if (geo == null) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return Center(child: ErrorView(message: _geoError ?? 'Peta belum bisa dimuat.', onRetry: () => _load(refresh: true)));
    }
    final myRegionId = AuthService.instance.user.value?.region?.id;
    final hasil = _hasil;
    final darurat = geo.regions.where((r) => r.darurat).toList();

    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: _ngemplak,
          initialZoom: 13,
          minZoom: 10,
          maxZoom: 18,
          onTap: (_, p) => _onMapTap(p),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: AppConfig.appPackage, // wajib (kebijakan tile OSM)
          ),
          PolygonLayer(polygons: [
            for (final r in geo.regions.where((r) => r.boundary.length >= 3))
              Polygon(
                points: r.boundary,
                color: SkkwColors.kerawananColor(hasil?.desaById[r.id]?.kategori).withValues(alpha: 0.55),
                borderColor: r.darurat
                    ? SkkwColors.sos
                    : r.id == myRegionId
                        ? SkkwColors.navy900
                        : Colors.white,
                borderStrokeWidth: r.darurat ? 3.5 : (r.id == myRegionId ? 3 : 2),
              ),
          ]),
          if (_showLandmarks)
            MarkerLayer(markers: [
              for (final l in geo.landmarks)
                Marker(
                  point: l.point,
                  width: 34,
                  height: 34,
                  child: GestureDetector(
                    onTap: () => _showLandmark(l),
                    child: _LandmarkIcon(category: l.category),
                  ),
                ),
            ]),
          if (hasil != null)
            MarkerLayer(markers: [
              for (final k in hasil.kejadian)
                Marker(point: k.point, width: 22, height: 22, child: _KejadianMarker(jenis: _jenis)),
            ]),
          MarkerLayer(markers: [
            for (final r in geo.regions)
              Marker(
                point: r.center,
                width: 140,
                height: 34,
                child: GestureDetector(
                  onTap: () => _openRegion(r),
                  child: Center(child: _DesaLabel(nama: r.name, desa: hasil?.desaById[r.id])),
                ),
              ),
          ]),
          const RichAttributionWidget(attributions: [
            TextSourceAttribution('© OpenStreetMap contributors'),
          ]),
        ],
      ),
      Positioned(
        left: 12,
        right: 12,
        top: 12 + (widget.fullscreen ? MediaQuery.paddingOf(context).top : 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JenisKerawananSwitch(value: _jenis, onChanged: (j) => setState(() => _jenis = j)),
          const SizedBox(height: 8),
          _StatusStrip(
            loading: _loading,
            diperbarui: _ker?.diperbaruiPada,
            error: _kerError,
            belumAda: _ker != null && hasil == null,
            onRetry: () => _load(refresh: true),
          ),
          if (darurat.isNotEmpty) ...[
            const SizedBox(height: 8),
            _BannerDarurat(regions: darurat),
          ],
        ]),
      ),
      Positioned(
        left: 12,
        bottom: 24,
        child: KerawananLegend(judul: _jenis.judul, items: hasil?.legenda ?? const []),
      ),
      Positioned(
        right: 12,
        bottom: 24,
        child: Column(children: [
          if (widget.fullscreen) ...[
            FloatingActionButton.small(
              heroTag: 'peta-refresh',
              tooltip: 'Muat ulang',
              backgroundColor: SkkwColors.surface,
              foregroundColor: SkkwColors.navy700,
              onPressed: _loading ? null : () => _load(refresh: true),
              child: const Icon(Icons.refresh),
            ),
            const SizedBox(height: 8),
          ],
          FloatingActionButton.small(
            heroTag: 'peta-fullscreen',
            tooltip: widget.fullscreen ? 'Keluar layar penuh' : 'Layar penuh',
            backgroundColor: SkkwColors.surface,
            foregroundColor: SkkwColors.navy700,
            onPressed: _toggleFullscreen,
            child: Icon(widget.fullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'peta-center',
            tooltip: 'Kecamatan Ngemplak',
            backgroundColor: SkkwColors.surface,
            foregroundColor: SkkwColors.navy700,
            onPressed: () => _map.move(_ngemplak, 13),
            child: const Icon(Icons.zoom_out_map),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'peta-me',
            tooltip: 'Lokasi saya',
            backgroundColor: SkkwColors.navy700,
            foregroundColor: Colors.white,
            onPressed: _myLocation,
            child: const Icon(Icons.my_location),
          ),
        ]),
      ),
    ]);
  }

  void _showLandmark(Landmark l) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: SkkwColors.surface,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _LandmarkIcon(category: l.category),
            const SizedBox(width: 12),
            Expanded(child: Text(l.name, style: Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height: 8),
          Text(l.category, style: Theme.of(context).textTheme.bodySmall),
          if (l.description != null && l.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l.description!),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => bukaArah(l.point.latitude, l.point.longitude),
            icon: const Icon(Icons.directions),
            label: const Text('Petunjuk arah'),
          ),
        ]),
      ),
    );
  }
}

/// Baris status di bawah filter: memuat, gagal (dengan Coba lagi), atau waktu pembaruan data.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.loading,
    required this.diperbarui,
    required this.error,
    required this.belumAda,
    required this.onRetry,
  });
  final bool loading;
  final DateTime? diperbarui;
  final String? error;
  final bool belumAda;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final String teks;
    Widget? leading;
    var galat = false;
    if (loading) {
      teks = 'Memuat data kerawanan…';
      leading = const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2));
    } else if (error != null) {
      teks = 'Data kerawanan gagal dimuat. $error';
      leading = const Icon(Icons.error_outline, size: 16, color: SkkwColors.sos);
      galat = true;
    } else if (belumAda) {
      teks = 'Data kerawanan jenis ini belum tersedia.';
      leading = const Icon(Icons.info_outline, size: 16, color: SkkwColors.inkMuted);
    } else {
      teks = 'Data diperbarui ${formatTanggal(diperbarui)}';
      leading = const Icon(Icons.update, size: 16, color: SkkwColors.inkMuted);
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: galat ? const Color(0xFFFDE7E5) : SkkwColors.surface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: galat ? SkkwColors.sos : SkkwColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          leading,
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              teks,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: galat ? const Color(0xFF8E1B12) : SkkwColors.inkMuted),
            ),
          ),
          if (galat) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: onRetry,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Text('Coba lagi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: SkkwColors.navy700)),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _BannerDarurat extends StatelessWidget {
  const _BannerDarurat({required this.regions});
  final List<Region> regions;

  @override
  Widget build(BuildContext context) {
    final nama = regions.map((r) => r.name).join(', ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SkkwColors.sos,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.warning_amber_rounded, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Area darurat (24 jam terakhir)',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            Text(nama,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}

/// Label di tengah desa: nama dan nilai indeks dari backend ("–" bila belum tersedia).
class _DesaLabel extends StatelessWidget {
  const _DesaLabel({required this.nama, required this.desa});
  final String nama;
  final KerawananDesa? desa;

  @override
  Widget build(BuildContext context) {
    final nilai = desa?.indeks;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SkkwColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SkkwColors.kerawananColor(desa?.kategori), width: 1.5),
      ),
      child: Text(
        '$nama · ${nilai ?? '–'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SkkwColors.ink),
      ),
    );
  }
}

class _KejadianMarker extends StatelessWidget {
  const _KejadianMarker({required this.jenis});
  final JenisKerawanan jenis;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SkkwColors.navy900,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Icon(jenis.ikonTerpilih, size: 12, color: Colors.white),
    );
  }
}

class _LandmarkIcon extends StatelessWidget {
  const _LandmarkIcon({required this.category});
  final String category;

  static (IconData, Color) style(String c) {
    final s = c.toLowerCase();
    if (s.contains('polisi') || s.contains('polsek') || s.contains('pos')) {
      return (Icons.local_police, SkkwColors.navy700);
    }
    if (s.contains('damkar') || s.contains('pemadam')) return (Icons.fire_truck, SkkwColors.riskTinggi);
    if (s.contains('rumah sakit') || s.contains('puskesmas') || s.contains('klinik') || s.contains('kesehatan')) {
      return (Icons.local_hospital, SkkwColors.sos);
    }
    if (s.contains('sekolah')) return (Icons.school, SkkwColors.navy500);
    if (s.contains('ibadah') || s.contains('masjid')) return (Icons.mosque, SkkwColors.riskAman);
    if (s.contains('kantor') || s.contains('desa') || s.contains('kecamatan')) {
      return (Icons.account_balance, SkkwColors.navy900);
    }
    return (Icons.place, SkkwColors.inkMuted);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = style(category);
    return Container(
      decoration: BoxDecoration(
        color: SkkwColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: color),
    );
  }
}

/// Detail kerawanan satu desa untuk jenis yang sedang dipilih. Semua angka berasal dari backend.
class _DesaSheet extends StatelessWidget {
  const _DesaSheet({
    required this.region,
    required this.jenis,
    required this.desa,
    required this.hasil,
    required this.diperbarui,
    required this.errorMessage,
  });
  final Region region;
  final JenisKerawanan jenis;
  final KerawananDesa? desa;
  final KerawananJenis? hasil;
  final DateTime? diperbarui;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = desa;
    final tersedia = d != null && d.tersedia;
    final warna = SkkwColors.kerawananColor(tersedia ? d.kategori : null);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Desa ${region.name}', style: t.titleLarge)),
          KerawananPill(kategori: tersedia ? d.kategori : null, label: tersedia ? d.kategoriLabel : null),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Icon(jenis.ikonTerpilih, size: 16, color: SkkwColors.navy500),
          const SizedBox(width: 6),
          Text(jenis.judul, style: t.bodySmall),
        ]),
        const SizedBox(height: 16),
        if (!tersedia)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: SkkwColors.ground, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.info_outline, color: SkkwColors.inkMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  errorMessage != null
                      ? 'Data kerawanan gagal dimuat. Muat ulang peta untuk mencoba lagi.'
                      : 'Data ${jenis.judul.toLowerCase()} untuk desa ini belum tersedia di server.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          )
        else ...[
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${d.indeks}', style: TextStyle(fontSize: 36, height: 1, fontWeight: FontWeight.w800, color: warna)),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 3),
              child: Text('/100 indeks kerawanan', style: TextStyle(color: SkkwColors.inkMuted, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (d.indeks ?? 0) / 100,
              minHeight: 8,
              backgroundColor: SkkwColors.ground,
              color: warna,
            ),
          ),
          const SizedBox(height: 16),
          _InfoRow(
            icon: Icons.event_note_outlined,
            label: 'KEJADIAN TERCATAT',
            child: Text(
              '${d.jumlahKejadian} kejadian${hasil != null && hasil!.jendelaHari > 0 ? ' dalam ${hasil!.jendelaHari} hari terakhir' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (d.rincianKeparahan.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.category_outlined,
              label: jenis == JenisKerawanan.kriminalitas ? 'KATEGORI KEJADIAN' : 'TINGKAT KEPARAHAN',
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                for (final e in d.rincianKeparahan.entries)
                  Pill(label: '${jenis == JenisKerawanan.kriminalitas ? 'Kriminalitas · ' : ''}${e.key} ${e.value}', bg: SkkwColors.navy100, fg: SkkwColors.navy700),
              ]),
            ),
          ],
          if (d.faktor.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionLabel('Faktor kerawanan'),
            for (final f in d.faktor) _FaktorTile(faktor: f),
          ],
        ],
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.update, size: 16, color: SkkwColors.inkMuted),
          const SizedBox(width: 6),
          Text('Data diperbarui ${formatTanggal(diperbarui)}', style: t.bodySmall),
        ]),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => bukaArah(region.center.latitude, region.center.longitude),
          icon: const Icon(Icons.directions),
          label: const Text('Petunjuk arah ke desa'),
        ),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.child});
  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: SkkwColors.ground, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: SkkwColors.navy500),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SkkwColors.inkMuted)),
            const SizedBox(height: 4),
            child,
          ]),
        ),
      ]),
    );
  }
}

class _FaktorTile extends StatelessWidget {
  const _FaktorTile({required this.faktor});
  final KerawananFaktor faktor;

  @override
  Widget build(BuildContext context) {
    final nilai = faktor.nilaiTeks;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(faktor.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (faktor.keterangan.isNotEmpty) Text(faktor.keterangan, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        const SizedBox(width: 12),
        Text(
          nilai ?? 'Belum tersedia',
          style: nilai == null
              ? const TextStyle(color: SkkwColors.inkMuted, fontWeight: FontWeight.w600)
              : monoStyle(size: 14),
        ),
      ]),
    );
  }
}
