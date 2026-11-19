import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../models/report.dart';

class ReportService {
  ReportService._();
  static final ReportService instance = ReportService._();

  final _api = ApiClient.instance;
  static const _storeKey = 'my_reports';

  Future<List<PublicReport>> publicReports() async {
    final res = await _api.dio.get('/public/laporan');
    final data = res.data is Map ? res.data['data'] : res.data;
    return ((data ?? []) as List)
        .map((r) => PublicReport.fromJson(Map<String, dynamic>.from(r)))
        .toList();
  }

  /// Kirim laporan → kembalikan tracking_code
  Future<String> submit({
    int? regionId,
    required String regionName,
    required String title,
    required String body,
    required String category,
    required bool diWilayahNgemplak,
    String? address,
    String? reporterName,
    double? latitude,
    double? longitude,
    List<XFile> photos = const [],
  }) async {
    // Foto bukti dikirim sebagai multipart/form-data: photos[]=file1&photos[]=file2
    // Di luar Ngemplak (tidak) wajib address + region_id; di dalam (ya) desa ditentukan server dari GPS.
    final form = FormData.fromMap({
      'di_wilayah_ngemplak': diWilayahNgemplak ? 'ya' : 'tidak',
      'region_id': ?regionId,
      'address': ?address,
      'title': title,
      'body': body,
      'category': category,
      'reporter_name': ?reporterName,
      'latitude': ?latitude,
      'longitude': ?longitude,
    });
    for (final p in photos) {
      // fromBytes agar jalan juga di web (tidak ada path file)
      form.files.add(MapEntry(
        'photos[]',
        MultipartFile.fromBytes(await p.readAsBytes(), filename: p.name),
      ));
    }
    final res = await _api.dio.post(
      '/public/laporan',
      data: form,
      options: Options(sendTimeout: const Duration(seconds: 60)),
    );
    final code = (res.data['tracking_code'] ?? res.data['code'] ?? '').toString();
    await _saveMine(MyReport(
      code: code,
      title: title,
      category: category,
      regionName: regionName,
      createdAt: DateTime.now(),
    ));
    return code;
  }

  /// Status laporan dari kode lacak. null jika tidak ditemukan.
  Future<Map<String, dynamic>?> track(String code) async {
    try {
      final res = await _api.dio.get('/public/laporan/lacak/${Uri.encodeComponent(code.trim())}');
      return Map<String, dynamic>.from(res.data['data']);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<List<MyReport>> myReports() async {
    final raw = await _api.storage.read(key: _storeKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => MyReport.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Ambil status terbaru setiap laporan saya dari server
  Future<List<MyReport>> refreshMyReports() async {
    final list = await myReports();
    for (final r in list) {
      try {
        final d = await track(r.code);
        if (d != null && d['status'] != null) r.status = d['status'].toString();
      } catch (_) {/* biarkan status lama bila gagal */}
    }
    await _writeAll(list);
    return list;
  }

  Future<void> addByCode(String code) async {
    final d = await track(code);
    if (d == null) throw 'Kode laporan tidak ditemukan.';
    await _saveMine(MyReport(
      code: code.trim(),
      title: (d['title'] ?? '').toString(),
      category: (d['category'] ?? '').toString(),
      regionName: '',
      createdAt: DateTime.tryParse(d['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      status: (d['status'] ?? 'pending').toString(),
    ));
  }

  Future<void> _saveMine(MyReport r) async {
    final list = await myReports();
    list.removeWhere((e) => e.code == r.code);
    list.insert(0, r);
    await _writeAll(list);
  }

  Future<void> _writeAll(List<MyReport> list) =>
      _api.storage.write(key: _storeKey, value: jsonEncode(list.map((e) => e.toJson()).toList()));
}
