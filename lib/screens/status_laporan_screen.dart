import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/report.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import 'buat_laporan_screen.dart';

class StatusLaporanScreen extends StatefulWidget {
  const StatusLaporanScreen({super.key});
  @override
  State<StatusLaporanScreen> createState() => StatusLaporanScreenState();
}

class StatusLaporanScreenState extends State<StatusLaporanScreen> {
  List<MyReport> _items = [];
  bool _loading = true;

  static const _tabs = ['Semua', 'Terkirim', 'Diproses', 'Selesai'];

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    // tampilkan data lokal dulu, lalu segarkan status dari server
    final local = await ReportService.instance.myReports();
    if (!mounted) return;
    setState(() {
      _items = local;
      _loading = local.isEmpty;
    });
    final fresh = await ReportService.instance.refreshMyReports();
    if (!mounted) return;
    setState(() {
      _items = fresh;
      _loading = false;
    });
  }

  List<MyReport> _filter(String tab) =>
      tab == 'Semua' ? _items : _items.where((r) => ReportStatus.from(r.status).label == tab).toList();

  Future<void> _lacak() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lacak laporan'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          style: monoStyle(size: 15),
          decoration: const InputDecoration(labelText: 'ID laporan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Lacak')),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;
    try {
      await ReportService.instance.addByCode(code);
      await reload();
      if (mounted) showSnack(context, 'Laporan ditambahkan ke daftar.');
    } catch (e) {
      if (mounted) showSnack(context, e is String ? e : ApiClient.errorMessage(e), error: true);
    }
  }

  Future<void> _buat() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BuatLaporanScreen()));
    reload();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Laporan Saya'),
          actions: [
            IconButton(tooltip: 'Lacak dengan ID', onPressed: _lacak, icon: const Icon(Icons.search)),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
            indicatorColor: SkkwColors.amber500,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              for (final t in _tabs)
                Tab(text: t == 'Semua' ? t : '$t (${_filter(t).length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'buat-laporan',
          onPressed: _buat,
          backgroundColor: SkkwColors.navy700,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.edit_note),
          label: const Text('Buat laporan', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(children: [
                for (final t in _tabs)
                  RefreshIndicator(
                    onRefresh: reload,
                    child: _List(items: _filter(t)),
                  ),
              ]),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.items});
  final List<MyReport> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return ListView(children: const [
        EmptyView(
          icon: Icons.assignment_outlined,
          title: 'Belum ada laporan',
          subtitle: 'Laporan yang Anda kirim dari aplikasi ini akan muncul di sini.',
        ),
      ]);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _ReportCard(r: items[i]),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.r});
  final MyReport r;

  @override
  Widget build(BuildContext context) {
    final status = ReportStatus.from(r.status);
    final step = switch (status.label) { 'Diproses' => 1, 'Selesai' => 2, _ => 0 };
    final rejected = status == ReportStatus.ditolak;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconBox(icon: JenisLaporan.iconFor(r.category), size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.code, style: monoStyle(size: 12, color: SkkwColors.inkMuted)),
                const SizedBox(height: 2),
                Text(r.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(width: 8),
            StatusPill(status: r.status),
          ]),
          const SizedBox(height: 8),
          Text(
            [r.category, if (r.regionName.isNotEmpty) r.regionName, formatTanggal(r.createdAt)].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (rejected)
            const Text('Laporan ditolak atau ditandai tidak valid oleh petugas.',
                style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)))
          else
            _Timeline(step: step),
        ]),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Terkirim', 'Diproses', 'Selesai'];
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        Column(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= step ? SkkwColors.navy700 : SkkwColors.surface,
              border: Border.all(color: i <= step ? SkkwColors.navy700 : SkkwColors.line, width: 2),
            ),
            child: i <= step ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
          ),
          const SizedBox(height: 4),
          Text(labels[i],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: i <= step ? SkkwColors.navy700 : SkkwColors.inkMuted,
              )),
        ]),
        if (i < labels.length - 1)
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
              color: i < step ? SkkwColors.navy700 : SkkwColors.line,
            ),
          ),
      ],
    ]);
  }
}
