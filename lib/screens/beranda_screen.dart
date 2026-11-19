import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/report.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import 'buat_laporan_screen.dart';
import 'notifikasi_screen.dart';

/// Ambang peringatan dini (samakan dengan AiService di backend)
const kAmbangPeringatan = 65;

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key, required this.onNavigate});
  final void Function(int tab) onNavigate;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  late Future<List<PublicReport>> _reports;

  @override
  void initState() {
    super.initState();
    _reports = ReportService.instance.publicReports();
  }

  Future<void> _refresh() async {
    final f = ReportService.instance.publicReports();
    setState(() => _reports = f);
    try {
      await AuthService.instance.me();
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUser?>(
      valueListenable: AuthService.instance.user,
      builder: (context, user, _) {
        final region = user?.region;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _Header(user: user)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              sliver: SliverList.list(children: [
                if (region != null) _RsiCard(region: region, onOpenMap: () => widget.onNavigate(1)),
                if (region != null && region.riskScore >= kAmbangPeringatan) ...[
                  const SizedBox(height: 12),
                  _WarningBanner(region: region),
                ],
                const SectionLabel('Pintasan'),
                Row(children: [
                  _Shortcut(
                    icon: Icons.edit_note,
                    label: 'Buat\nLaporan',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const BuatLaporanScreen())),
                  ),
                  const SizedBox(width: 12),
                  _Shortcut(icon: Icons.map_outlined, label: 'Peta\nRisiko', onTap: () => widget.onNavigate(1)),
                  const SizedBox(width: 12),
                  _Shortcut(icon: Icons.track_changes, label: 'Status\nLaporan', onTap: () => widget.onNavigate(2)),
                  const SizedBox(width: 12),
                  _Shortcut(icon: Icons.call_outlined, label: 'Telepon\n112', onTap: telepon112),
                ]),
                const SectionLabel('Kejadian terkini'),
                FutureBuilder<List<PublicReport>>(
                  future: _reports,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snap.hasError) {
                      return ErrorView(message: ApiClient.errorMessage(snap.error!), onRetry: _refresh);
                    }
                    final items = snap.data!.take(8).toList();
                    if (items.isEmpty) {
                      return const EmptyView(icon: Icons.inbox_outlined, title: 'Belum ada kejadian dilaporkan');
                    }
                    return Card(
                      child: Column(children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const Divider(height: 1, color: SkkwColors.line),
                          _ReportTile(r: items[i]),
                        ],
                      ]),
                    );
                  },
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user});
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: SkkwColors.navy900,
      padding: EdgeInsets.fromLTRB(20, top + 16, 8, 20),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Halo,', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
            const SizedBox(height: 2),
            Text(user?.name ?? 'Warga',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis),
            if (user?.region != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(children: [
                  const Icon(Icons.place_outlined, size: 14, color: SkkwColors.amber500),
                  const SizedBox(width: 4),
                  Text('Desa ${user!.region!.name}',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                ]),
              ),
          ]),
        ),
        IconButton(
          tooltip: 'Notifikasi',
          iconSize: 26,
          color: Colors.white,
          onPressed: () =>
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotifikasiScreen())),
          icon: const Icon(Icons.notifications_none),
        ),
      ]),
    );
  }
}

class _RsiCard extends StatelessWidget {
  const _RsiCard({required this.region, required this.onOpenMap});
  final UserRegion region;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final score = region.riskScore;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpenMap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text('INDEKS RISIKO DESA (RSI)',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SkkwColors.inkMuted)),
              ),
              RiskPill(score: score),
            ]),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('$score',
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: SkkwColors.riskColor(score), height: 1)),
              const Padding(
                padding: EdgeInsets.only(bottom: 4, left: 4),
                child: Text('/100', style: TextStyle(color: SkkwColors.inkMuted, fontWeight: FontWeight.w600)),
              ),
              const Spacer(),
              Text('Desa ${region.name}', style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: score / 100,
                minHeight: 8,
                backgroundColor: SkkwColors.ground,
                color: SkkwColors.riskColor(score),
              ),
            ),
            const SizedBox(height: 8),
            const Row(children: [
              Text('Lihat di peta risiko', style: TextStyle(color: SkkwColors.navy500, fontWeight: FontWeight.w700, fontSize: 13)),
              Icon(Icons.chevron_right, color: SkkwColors.navy500, size: 18),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.region});
  final UserRegion region;

  @override
  Widget build(BuildContext context) {
    final level = region.riskScore >= 85 ? 'KRITIS' : 'TINGGI';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SkkwColors.amber100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SkkwColors.amber500),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.warning_amber_rounded, color: Color(0xFF7C4A03)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Peringatan dini · $level',
                style: const TextStyle(fontWeight: FontWeight.w800, color: SkkwColors.navy900)),
            const SizedBox(height: 2),
            Text(
              'Tingkat risiko di Desa ${region.name} sedang ${level.toLowerCase()}. '
              'Tingkatkan kewaspadaan dan segera laporkan kejadian mencurigakan.',
              style: const TextStyle(fontSize: 13, color: SkkwColors.navy900),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(children: [
              IconBox(icon: icon, size: 40),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.r});
  final PublicReport r;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: IconBox(icon: JenisLaporan.iconFor(r.category), size: 40),
      title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text(
        [if (r.regionName != null) r.regionName!, waktuRelatif(r.createdAt)].join(' · '),
        style: const TextStyle(fontSize: 12, color: SkkwColors.inkMuted),
      ),
      trailing: StatusPill(status: r.status),
    );
  }
}
