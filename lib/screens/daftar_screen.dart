import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/region.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});
  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  List<Region> _regions = [];
  String? _loadError;
  int? _regionId;
  bool _obscure = true;
  bool _setuju = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRegions();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _loadRegions() async {
    setState(() => _loadError = null);
    try {
      final data = await MapService.instance.load();
      if (mounted) setState(() => _regions = data.regions);
    } catch (e) {
      if (mounted) setState(() => _loadError = ApiClient.errorMessage(e));
    }
  }

  /// Sama dengan normalisasi di server: +62 / 62 → 0, buang spasi & tanda hubung
  static String _normalPhone(String v) {
    final d = v.replaceAll(RegExp(r'\D'), '');
    return d.startsWith('62') ? '0${d.substring(2)}' : d;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_setuju) {
      setState(() => _error = 'Centang pernyataan data benar terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.register(
        name: _name.text,
        phone: _normalPhone(_phone.text),
        email: _email.text,
        regionId: _regionId!,
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (e) {
      if (mounted) setState(() => _error = ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: SkkwColors.navy900,
      appBar: AppBar(
        backgroundColor: SkkwColors.navy900,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const BrandMark(size: 48),
              const SizedBox(height: 16),
              Text('Daftar Akun Warga', style: t.headlineMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 6),
              Text('Buat akun untuk mengirim laporan dan memantau status laporan Anda.',
                  style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.72))),
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
            decoration: const BoxDecoration(
              color: SkkwColors.ground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nama lengkap',
                      prefixIcon: Icon(Icons.badge_outlined),
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().length < 3) ? 'Nama minimal 3 huruf' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP',
                      hintText: '081234567890',
                      prefixIcon: Icon(Icons.phone_outlined),
                      helperText: 'Dipakai untuk masuk dan dihubungi petugas',
                    ),
                    validator: (v) => RegExp(r'^08[0-9]{8,11}$').hasMatch(_normalPhone(v ?? ''))
                        ? null
                        : 'Nomor HP tidak valid. Contoh: 081234567890',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email (opsional)',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return null;
                      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s) ? null : 'Format email tidak valid';
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_loadError != null)
                    ErrorView(message: _loadError!, onRetry: _loadRegions)
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _regionId,
                      key: ValueKey('region-${_regions.length}'),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Desa tempat tinggal',
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                      hint: Text(_regions.isEmpty ? 'Memuat daftar desa…' : 'Pilih desa'),
                      items: [
                        for (final r in _regions) DropdownMenuItem(value: r.id, child: Text(r.name)),
                      ],
                      onChanged: (v) => setState(() => _regionId = v),
                      validator: (v) => v == null ? 'Pilih desa tempat tinggal' : null,
                    ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: 'Kata sandi',
                      helperText: 'Minimal 8 karakter',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 8) ? 'Kata sandi minimal 8 karakter' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Ulangi kata sandi',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                    validator: (v) => v != _password.text ? 'Kata sandi tidak sama' : null,
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: _setuju,
                    onChanged: (v) => setState(() => _setuju = v ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'Saya menyatakan data di atas benar dan bersedia dihubungi petugas terkait laporan saya.',
                      style: t.bodySmall,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE7E5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline, color: Color(0xFF8E1B12), size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFF8E1B12)))),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _loading || _regions.isEmpty ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Text('Daftar'),
                  ),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Sudah punya akun?', style: t.bodySmall),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Masuk'),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
