import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'config.dart';

class ApiClient {
  ApiClient._() {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.read(key: 'token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (e, handler) async {
        // Token hilang/kedaluwarsa → hapus token lalu arahkan ke layar Masuk
        if (e.response?.statusCode == 401 && !e.requestOptions.path.endsWith('/login')) {
          await storage.delete(key: 'token');
          onUnauthorized?.call();
        }
        handler.next(e);
      },
    ));
  }
  static final ApiClient instance = ApiClient._();

  /// Diisi di main.dart untuk kembali ke layar Masuk saat 401
  void Function()? onUnauthorized;

  final storage = const FlutterSecureStorage();
  final dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Accept': 'application/json'},
  ));

  /// Ambil pesan error dari respons Laravel ({message} atau {errors})
  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['errors'] is Map) {
        final first = (data['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (data is Map && data['message'] != null) return data['message'].toString();
      if (e.response?.statusCode == 429) return 'Terlalu banyak permintaan. Tunggu 1 menit lalu coba lagi.';
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'Tidak dapat terhubung ke server. Periksa koneksi dan alamat server.';
      }
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }
}
