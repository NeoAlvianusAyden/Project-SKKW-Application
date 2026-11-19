import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/report.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import 'beranda_screen.dart' show kAmbangPeringatan;

/// Sementara disusun dari data yang ada (RSI desa + status laporan saya)
/// sampai endpoint GET /api/v1/notifikasi tersedia.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});
  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  late Future<List<MyReport>> _reports;

  @override
  void initState() {
    super.initState();
    _reports = ReportService.instance.refreshMyReports();
  }

  static const _saran = [
    'Kunci pintu rumah dan kendaraan, pasang kunci ganda pada motor.',
    'Aktifkan kembali ronda / siskamling malam di lingkungan RT.',
    'Laporkan orang atau kendaraan mencurigakan lewat aplikasi.',
    'Simpan nomor darurat 112 dan kontak perangkat desa.',
  ];

  @override
  Widget build(BuildContext context) {
    final region = AuthService.instance.user.value?.region;
    final warn = region != null && region.riskScore >= kAmbangPeringatan;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: FutureBuilder<List<MyReport>>(
        future: _reports,
        builder: (context, snap) {
          final reports = snap.data ?? const <MyReport>[];
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            const SectionLabel('Peringatan dini'),
            if (warn)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SkkwColors.amber100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SkkwColors.amber500),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFF7C4A03)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Risiko ${SkkwColors.riskLabel(region.riskScore)} di Desa ${region.name}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: SkkwColors.navy900)),
                    ),
                    RiskPill(score: region.riskScore),
                  ]),
                  const SizedBox(height: 8),
                  Text('Skor RSI ${region.riskScore}/100 melewati ambang peringatan ($kAmbangPeringatan).',
                      style: const TextStyle(fontSize: 13, color: SkkwColors.navy900)),
                  const SizedBox(height: 12),
                  const Text('SARAN TINDAKAN',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Color(0xFF7C4A03))),
                  const SizedBox(height: 6),
                  for (final s in _saran)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('•  ', style: TextStyle(color: SkkwColors.navy900)),
                        Expanded(child: Text(s, style: const TextStyle(fontSize: 13, color: SkkwColors.navy900))),
                      ]),
                    ),
                ]),
              )
            else
              Card(
                child: ListTile(
                  leading: const IconBox(icon: Icons.verified_user_outlined, bg: Color(0xFFDDF3E6), fg: Color(0xFF14532D)),
                  title: const Text('Tidak ada peringatan aktif', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(region == null
                      ? 'Akun belum terhubung ke desa.'
                      : 'Desa ${region.name} dalam kondisi ${SkkwColors.riskLabel(region.riskScore).toLowerCase()}.'),
                ),
              ),
            const SectionLabel('Update laporan'),
            if (snap.connectionState != ConnectionState.done)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else if (reports.isEmpty)
              const EmptyView(icon: Icons.notifications_none, title: 'Belum ada update laporan')
            else
              Card(
                child: Column(children: [
                  for (var i = 0; i < reports.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: SkkwColors.line),
                    ListTile(
                      leading: IconBox(icon: JenisLaporan.iconFor(reports[i].category), size: 40),
                      title: Text(reports[i].title,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(
                        'Status: ${ReportStatus.from(reports[i].status).label} · ${waktuRelatif(reports[i].createdAt)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: StatusPill(status: reports[i].status),
                    ),
                  ],
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
