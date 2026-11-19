import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../core/api_client.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';
import 'survei_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});
  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> with WidgetsBindingObserver {
  bool _notif = true;
  bool _lokasi = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPrefs();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkLocation();
  }

  Future<void> _loadPrefs() async {
    final v = await ApiClient.instance.storage.read(key: 'pref_notif');
    if (mounted) setState(() => _notif = v != 'false');
    await _checkLocation();
  }

  Future<void> _checkLocation() async {
    final p = await Geolocator.checkPermission();
    if (mounted) {
      setState(() => _lokasi = p == LocationPermission.always || p == LocationPermission.whileInUse);
    }
  }

  Future<void> _toggleLokasi(bool v) async {
    if (v) {
      final p = await Geolocator.requestPermission();
      if (p == LocationPermission.deniedForever) await Geolocator.openAppSettings();
    } else {
      await Geolocator.openAppSettings();
    }
    await _checkLocation();
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk kembali untuk memakai aplikasi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar', style: TextStyle(color: SkkwColors.sos)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.instance.logout();
    if (mounted) Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ValueListenableBuilder<AppUser?>(
        valueListenable: AuthService.instance.user,
        builder: (context, user, _) {
          if (user == null) return const SizedBox.shrink();
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: SkkwColors.navy700,
                    child: Text(user.initials,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      const Pill(label: 'Warga terverifikasi', bg: SkkwColors.navy100, fg: SkkwColors.navy700, icon: Icons.verified),
                    ]),
                  ),
                ]),
              ),
            ),
            const SectionLabel('Data akun'),
            Card(
              child: Column(children: [
                _InfoTile(icon: Icons.phone_outlined, label: 'Nomor HP', value: user.phone ?? '-'),
                const Divider(height: 1, color: SkkwColors.line),
                _InfoTile(icon: Icons.email_outlined, label: 'Email', value: user.email ?? '-'),
                const Divider(height: 1, color: SkkwColors.line),
                _InfoTile(
                  icon: Icons.home_work_outlined,
                  label: 'Desa',
                  value: user.region?.name ?? '-',
                  trailing: user.region == null ? null : RiskPill(score: user.region!.riskScore),
                ),
              ]),
            ),
            const SectionLabel('Pengaturan'),
            Card(
              child: Column(children: [
                SwitchListTile(
                  value: _notif,
                  onChanged: (v) {
                    setState(() => _notif = v);
                    ApiClient.instance.storage.write(key: 'pref_notif', value: '$v');
                  },
                  secondary: const Icon(Icons.notifications_outlined, color: SkkwColors.navy500),
                  title: const Text('Notifikasi peringatan dini', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Kabar risiko tinggi di desa Anda'),
                ),
                const Divider(height: 1, color: SkkwColors.line),
                SwitchListTile(
                  value: _lokasi,
                  onChanged: _toggleLokasi,
                  secondary: const Icon(Icons.location_on_outlined, color: SkkwColors.navy500),
                  title: const Text('Akses lokasi', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Dibutuhkan untuk laporan'),
                ),
              ]),
            ),
            const SectionLabel('Lainnya'),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.fact_check_outlined, color: SkkwColors.navy500),
                  title: const Text('Survei kepuasan layanan', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Bantu kami menilai keamanan desa'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SurveiScreen())),
                ),
                const Divider(height: 1, color: SkkwColors.line),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: SkkwColors.navy500),
                  title: const Text('Tentang aplikasi', style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'SKKW Ngemplak',
                    applicationVersion: '1.0.0',
                    children: [
                      const Text('Sistem Keamanan dan Kewaspadaan Wilayah, Kecamatan Ngemplak, Kabupaten Boyolali.'),
                      const SizedBox(height: 8),
                      Text('Server: ${AppConfig.baseUrl}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: SkkwColors.sos,
                side: const BorderSide(color: SkkwColors.sos, width: 1.5),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ]);
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value, this.trailing});
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: SkkwColors.navy500),
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: SkkwColors.ink, fontSize: 15)),
        trailing: trailing,
      );
}
