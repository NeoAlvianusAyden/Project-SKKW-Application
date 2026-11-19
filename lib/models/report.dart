import 'package:flutter/material.dart';
import '../core/utils.dart';

/// Status laporan backend → label & warna tampilan
class ReportStatus {
  final String label;
  final Color bg;
  final Color fg;
  const ReportStatus(this.label, this.bg, this.fg);

  static const terkirim = ReportStatus('Terkirim', Color(0xFFE4ECF6), Color(0xFF16396B));
  static const diproses = ReportStatus('Diproses', Color(0xFFFDEBDD), Color(0xFF9A3412));
  static const selesai = ReportStatus('Selesai', Color(0xFFDDF3E6), Color(0xFF14532D));
  static const ditolak = ReportStatus('Ditolak', Color(0xFFECEEF1), Color(0xFF4B5563));

  static ReportStatus from(String? s) {
    switch ((s ?? '').toLowerCase()) {
      case 'assigned':
      case 'diproses':
      case 'processing':
        return diproses;
      case 'resolved':
      case 'selesai':
      case 'done':
        return selesai;
      case 'rejected':
      case 'ditolak':
      case 'palsu':
        return ditolak;
      default:
        return terkirim;
    }
  }
}

/// Jenis laporan: label di UI → nilai `category` yang dikirim ke backend
class JenisLaporan {
  final String label;
  final String value;
  final IconData icon;
  const JenisLaporan(this.label, this.value, this.icon);

  static const all = [
    JenisLaporan('Kriminalitas', 'Kriminalitas', Icons.local_police_outlined),
    JenisLaporan('Kebakaran', 'Kebakaran', Icons.local_fire_department_outlined),
    JenisLaporan('Bencana alam', 'Bencana', Icons.flood_outlined),
    JenisLaporan('Fasilitas umum', 'Infrastruktur', Icons.construction_outlined),
  ];

  static IconData iconFor(String? category) {
    final c = (category ?? '').toLowerCase();
    if (c.contains('krim') || c.contains('ketertiban')) return Icons.local_police_outlined;
    if (c.contains('bakar')) return Icons.local_fire_department_outlined;
    if (c.contains('bencana')) return Icons.flood_outlined;
    if (c.contains('infra')) return Icons.construction_outlined;
    return Icons.report_outlined;
  }
}

class PublicReport {
  final int id;
  final String title;
  final String category;
  final String status;
  final DateTime? createdAt;
  final String? regionName;

  PublicReport({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    this.createdAt,
    this.regionName,
  });

  factory PublicReport.fromJson(Map<String, dynamic> j) {
    final r = j['region'];
    return PublicReport(
      id: toInt(j['id']),
      title: (j['title'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      status: (j['status'] ?? '').toString(),
      createdAt: parseDate(j['created_at']),
      regionName: r is Map ? r['name']?.toString() : r?.toString(),
    );
  }
}

/// Laporan milik user yang disimpan lokal (kode lacak), sampai endpoint "Laporan Saya" tersedia
class MyReport {
  final String code;
  final String title;
  final String category;
  final String regionName;
  final DateTime createdAt;
  String status;

  MyReport({
    required this.code,
    required this.title,
    required this.category,
    required this.regionName,
    required this.createdAt,
    this.status = 'pending',
  });

  Map<String, dynamic> toJson() => {
        'code': code,
        'title': title,
        'category': category,
        'region_name': regionName,
        'created_at': createdAt.toIso8601String(),
        'status': status,
      };

  factory MyReport.fromJson(Map<String, dynamic> j) => MyReport(
        code: j['code'].toString(),
        title: (j['title'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        regionName: (j['region_name'] ?? '').toString(),
        createdAt: parseDate(j['created_at']) ?? DateTime.now(),
        status: (j['status'] ?? 'pending').toString(),
      );
}
