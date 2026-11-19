import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/user.dart';

/// Menyimpan sesi login; layar mendengarkan perubahan user lewat [AuthService.user].
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _api = ApiClient.instance;
  final ValueNotifier<AppUser?> user = ValueNotifier(null);

  Future<AppUser> login(String login, String password) async {
    final res = await _api.dio.post('/v1/login', data: {
      'login': login.trim(),
      'password': password,
      'device_name': 'skkw-mobile',
    });
    return _saveSession(res.data);
  }

  /// Daftar akun warga baru; server langsung mengembalikan token (otomatis masuk)
  Future<AppUser> register({
    required String name,
    required String phone,
    String? email,
    required int regionId,
    required String password,
  }) async {
    final res = await _api.dio.post('/v1/register', data: {
      'name': name.trim(),
      'phone': phone.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'region_id': regionId,
      'password': password,
      'password_confirmation': password,
      'device_name': 'skkw-mobile',
    });
    return _saveSession(res.data);
  }

  Future<AppUser> _saveSession(dynamic data) async {
    await _api.storage.write(key: 'token', value: data['token'].toString());
    final u = AppUser.fromJson(Map<String, dynamic>.from(data['user']));
    user.value = u;
    return u;
  }

  Future<bool> hasToken() async => (await _api.storage.read(key: 'token')) != null;

  Future<AppUser?> me() async {
    if (!await hasToken()) return null;
    final res = await _api.dio.get('/v1/me');
    final u = AppUser.fromJson(Map<String, dynamic>.from(res.data['user']));
    user.value = u;
    return u;
  }

  Future<void> logout() async {
    try {
      await _api.dio.post('/v1/logout');
    } catch (_) {
      // tetap keluar walau server tidak bisa dihubungi
    } finally {
      await _api.storage.delete(key: 'token');
      user.value = null;
    }
  }
}
