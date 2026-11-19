import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../services/auth_service.dart';
import '../services/survei_service.dart';
import '../widgets/common.dart';

class SurveiScreen extends StatefulWidget {
  const SurveiScreen({super.key});
  @override
  State<SurveiScreen> createState() => _SurveiScreenState();
}

class _SurveiScreenState extends State<SurveiScreen> {
  final _comment = TextEditingController();
  final _scores = <String, double>{
    'Rasa aman di lingkungan': 70,
    'Kecepatan respons petugas': 70,
    'Sikap & kinerja petugas': 70,
    'Keterbukaan informasi': 70,
  };
  bool _sending = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = AuthService.instance.user.value;
    if (user?.region == null) {
      showSnack(context, 'Akun belum terhubung ke desa.', error: true);
      return;
    }
    final v = _scores.values.map((e) => e.round()).toList();
    setState(() => _sending = true);
    try {
      await SurveiService.instance.sendSurvey(
        regionId: user!.region!.id,
        name: user.name,
        keamanan: v[0],
        respon: v[1],
        petugas: v[2],
        transparansi: v[3],
        comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, 'Terima kasih, survei terkirim.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, ApiClient.errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final region = AuthService.instance.user.value?.region;
    return Scaffold(
      appBar: AppBar(title: const Text('Survei Kepuasan')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        Text('Beri nilai 0–100 untuk layanan keamanan di Desa ${region?.name ?? '-'}.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: SkkwColors.inkMuted)),
        for (final k in _scores.keys) ...[
          SectionLabel(k, trailing: Text('${_scores[k]!.round()}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: SkkwColors.navy700))),
          Card(
            child: Slider(
              value: _scores[k]!,
              min: 0,
              max: 100,
              divisions: 20,
              label: '${_scores[k]!.round()}',
              onChanged: (v) => setState(() => _scores[k] = v),
            ),
          ),
        ],
        const SectionLabel('Saran (opsional)'),
        TextField(
          controller: _comment,
          minLines: 3,
          maxLines: 6,
          maxLength: 500,
          decoration: const InputDecoration(hintText: 'Tulis saran untuk petugas atau pemerintah desa'),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _sending ? null : _submit,
          child: _sending
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : const Text('Kirim Survei'),
        ),
      ]),
    );
  }
}
