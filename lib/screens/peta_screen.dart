import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/region.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import '../widgets/common.dart';

class PetaScreen extends StatefulWidget {
  const PetaScreen({super.key});
  @override
  State<PetaScreen> createState() => _PetaScreenState();
}

class _PetaScreenState extends State<PetaScreen> {
  final _map = MapController();
  late Future<MapData> _data;
  bool _showLandmarks = true;

  static const _ngemplak = LatLng(-7.549, 110.852);

  @override
  void initState() {
    super.initState();
    _data = MapService.instance.load();
  }

  void _reload() => setState(() => _data = MapService.instance.load(refresh: true));

  Future<void> _myLocation() async {
    try {
      final p = await ambilLokasi();
      _map.move(LatLng(p.latitude, p.longitude), 15);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    }
  }

  void _openRegion(Region r) {
    _map.move(r.center, 14);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: SkkwColors.surface,
      builder: (_) => _RegionSheet(region: r),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Risiko'),
        actions: [
          IconButton(
            tooltip: _showLandmarks ? 'Sembunyikan fasilitas' : 'Tampilkan fasilitas',
            onPressed: () => setState(() => _showLandmarks = !_showLandmarks),
            icon: Icon(_showLandmarks ? Icons.layers : Icons.layers_outlined),
          ),
          IconButton(tooltip: 'Muat ulang', onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<MapData>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: ErrorView(message: ApiClient.errorMessage(snap.error!), onRetry: _reload));
          }
          final data = snap.data!;
          final myRegionId = AuthService.instance.user.value?.region?.id;
          return Stack(children: [
            FlutterMap(
              mapController: _map,
              options: const MapOptions(
                initialCenter: _ngemplak,
                initialZoom: 13,
                minZoom: 10,
                maxZoom: 18,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: AppConfig.appPackage, // wajib (kebijakan tile OSM)
                ),
                PolygonLayer(polygons: [
                  for (final r in data.regions.where((r) => r.boundary.length >= 3))
                    Polygon(
                      points: r.boundary,
                      color: r.darurat
                          ? SkkwColors.sos.withValues(alpha: 0.5)
                          : SkkwColors.riskColor(r.riskScore).withValues(alpha: 0.32),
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
                    for (final l in data.landmarks)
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
                MarkerLayer(markers: [
                  for (final r in data.regions)
                    Marker(
                      point: r.center,
                      width: 120,
                      height: 34,
                      child: GestureDetector(
                        onTap: () => _openRegion(r),
                        child: Center(child: _RegionLabel(region: r)),
                      ),
                    ),
                ]),
                const RichAttributionWidget(attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ]),
              ],
            ),
            if (data.regions.any((r) => r.darurat))
              Positioned(
                left: 12,
                right: 12,
                top: 12,
                child: _BannerDarurat(regions: data.regions.where((r) => r.darurat).toList()),
              ),
            const Positioned(left: 12, bottom: 24, child: _Legend()),
            Positioned(
              right: 12,
              bottom: 24,
              child: Column(children: [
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
        },
      ),
    );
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

class _RegionLabel extends StatelessWidget {
  const _RegionLabel({required this.region});
  final Region region;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SkkwColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: region.darurat ? SkkwColors.sos : SkkwColors.riskColor(region.riskScore),
          width: region.darurat ? 2 : 1.5,
        ),
      ),
      child: Text(
        region.darurat ? '⚠ ${region.name}' : '${region.name} · ${region.riskScore}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SkkwColors.ink),
      ),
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

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget row(Color c, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SkkwColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SkkwColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        const Text('RSI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        row(SkkwColors.riskAman, 'Aman 0–39'),
        row(SkkwColors.riskSedang, 'Sedang 40–64'),
        row(SkkwColors.riskTinggi, 'Tinggi 65–84'),
        row(SkkwColors.riskKritis, 'Kritis 85–100'),
        row(SkkwColors.sos, 'Darurat (24 jam)'),
      ]),
    );
  }
}

class _RegionSheet extends StatelessWidget {
  const _RegionSheet({required this.region});
  final Region region;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final score = region.riskScore;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Desa ${region.name}', style: t.titleLarge)),
          RiskPill(score: score),
        ]),
        if (region.darurat) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: SkkwColors.sos, borderRadius: BorderRadius.circular(12)),
            child: Text(
              '⚠ DARURAT — ${[
                if (region.daruratKejadian > 0) '${region.daruratKejadian} kejadian darurat',
                if (region.daruratSos > 0) '${region.daruratSos} SOS aktif',
              ].join(' & ')} (24 jam terakhir)',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$score',
              style: TextStyle(fontSize: 36, height: 1, fontWeight: FontWeight.w800, color: SkkwColors.riskColor(score))),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 3),
            child: Text('/100 skor RSI', style: TextStyle(color: SkkwColors.inkMuted, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: score / 100,
            minHeight: 8,
            backgroundColor: SkkwColors.ground,
            color: SkkwColors.riskColor(score),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: SkkwColors.ground, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.insights_outlined, color: SkkwColors.navy500),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('FAKTOR DOMINAN', style: t.labelSmall?.copyWith(color: SkkwColors.inkMuted)),
                const SizedBox(height: 2),
                Text(
                  (region.dominantIssue == null || region.dominantIssue!.isEmpty) ? 'Belum ada data' : region.dominantIssue!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ]),
        ),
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
