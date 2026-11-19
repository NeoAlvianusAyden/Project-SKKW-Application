import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';

class LaporanTerkirimScreen extends StatelessWidget {
  const LaporanTerkirimScreen({
    super.key,
    required this.code,
    required this.title,
    required this.jenis,
    required this.regionName,
    required this.urgency,
  });
  final String code;
  final String title;
  final String jenis;
  final String regionName;
  final String urgency;

  String get _estimasi => switch (urgency) {
        'Darurat' => '± 15 menit',
        _ => '1×24 jam',
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 110, child: Text(k, style: t.bodySmall)),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
          children: [
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: Color(0xFFDDF3E6), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 52, color: Color(0xFF14532D)),
              ),
            ),
            const SizedBox(height: 20),
            Text('Laporan terkirim', textAlign: TextAlign.center, style: t.headlineMedium),
            const SizedBox(height: 6),
            Text('Terima kasih. Laporan Anda sudah diterima dan akan ditinjau petugas.',
                textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: SkkwColors.inkMuted)),
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ID LAPORAN', style: t.labelSmall?.copyWith(color: SkkwColors.inkMuted)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(child: SelectableText(code, style: monoStyle(size: 20, weight: FontWeight.w700))),
                    IconButton(
                      tooltip: 'Salin ID',
                      icon: const Icon(Icons.copy, color: SkkwColors.navy500),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        showSnack(context, 'ID laporan disalin');
                      },
                    ),
                  ]),
                  const Divider(height: 24, color: SkkwColors.line),
                  row('Judul', title),
                  row('Jenis', jenis),
                  row('Desa', regionName),
                  row('Urgensi', urgency),
                  row('Estimasi respons', _estimasi),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Text('Simpan ID ini untuk melacak status laporan. Laporan juga tersimpan di tab Laporan.',
                textAlign: TextAlign.center, style: t.bodySmall),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }
}
