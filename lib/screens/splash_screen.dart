import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/brand.dart';

/// Cek token tersimpan → /v1/me → Beranda, atau ke layar Masuk.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() => _error = null);
    final auth = AuthService.instance;
    try {
      final u = await auth.me();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(u == null ? '/login' : '/home');
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        Navigator.of(context).pushReplacementNamed('/login');
      } else {
        setState(() => _error = 'Tidak dapat terhubung ke server.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkkwColors.navy900,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const BrandMark(size: 72),
          const SizedBox(height: 16),
          const Text('SKKW Ngemplak',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Keamanan & Kewaspadaan Wilayah',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
          const SizedBox(height: 32),
          if (_error == null)
            const SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: SkkwColors.amber500),
            )
          else ...[
            Text(_error!, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _check,
              child: const Text('Coba lagi', style: TextStyle(color: SkkwColors.amber500)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacementNamed('/login'),
              child: Text('Ke layar Masuk', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
            ),
          ],
        ]),
      ),
    );
  }
}
