import 'package:flutter/material.dart';
import 'beranda_screen.dart';
import 'peta_screen.dart';
import 'profil_screen.dart';
import 'status_laporan_screen.dart';

/// Navigasi bawah 4 item: Beranda · Peta · Laporan · Profil
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _laporanKey = GlobalKey<StatusLaporanScreenState>();

  void _goTo(int i) {
    setState(() => _index = i);
    if (i == 2) _laporanKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          BerandaScreen(onNavigate: _goTo),
          const PetaScreen(),
          StatusLaporanScreen(key: _laporanKey),
          const ProfilScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Peta'),
          NavigationDestination(
              icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'Laporan'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
