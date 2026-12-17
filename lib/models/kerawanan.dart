import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../core/utils.dart';

/// Jenis kerawanan yang bisa dipilih di peta. [kode] sama dengan kunci `jenis` di API.
enum JenisKerawanan {
  banjir('banjir', 'Banjir', 'Kerawanan Banjir', Icons.water_drop_outlined, Icons.water_drop),
  kriminalitas('kriminalitas', 'Kriminalitas', 'Kerawanan Kriminalitas', Icons.local_police_outlined, Icons.local_police);

  const JenisKerawanan(this.kode, this.label, this.judul, this.ikon, this.ikonTerpilih);
  final String kode;
  final String label;
  final String judul;
  final IconData ikon;
  final IconData ikonTerpilih;
}

class KerawananFaktor {
  final String nama;
  final num? nilai;
  final String? satuan;
  final String keterangan;
  KerawananFaktor({required this.nama, this.nilai, this.satuan, required this.keterangan});

  /// Nilai siap tampil, atau null bila datanya belum tersedia di server.
  String? get nilaiTeks {
    final n = nilai;
    if (n == null) return null;
    final angka = n == n.roundToDouble() ? n.round().toString() : n.toStringAsFixed(1).replaceAll('.', ',');
    return satuan == null ? angka : '$angka $satuan';
  }

  factory KerawananFaktor.fromJson(Map<String, dynamic> j) => KerawananFaktor(
        nama: j['nama'].toString(),
        nilai: j['nilai'] == null ? null : num.tryParse(j['nilai'].toString()),
        satuan: j['satuan']?.toString(),
        keterangan: (j['keterangan'] ?? '').toString(),
      );
}

class KerawananDesa {
  final int regionId;
  final String kodeDesa;
  final String nama;
  final bool tersedia;
  final int? indeks;
  /// rendah | sedang | tinggi | sangat_tinggi; null = data belum tersedia
  final String? kategori;
  final String? kategoriLabel;
  final int jumlahKejadian;
  final Map<String, int> rincianKeparahan;
  final List<KerawananFaktor> faktor;

  KerawananDesa({
    required this.regionId,
    required this.kodeDesa,
    required this.nama,
    required this.tersedia,
    this.indeks,
    this.kategori,
    this.kategoriLabel,
    required this.jumlahKejadian,
    required this.rincianKeparahan,
    required this.faktor,
  });

  factory KerawananDesa.fromJson(Map<String, dynamic> j) {
    final rincian = j['rincian_keparahan'] is Map ? Map<String, dynamic>.from(j['rincian_keparahan']) : const <String, dynamic>{};
    return KerawananDesa(
      regionId: toInt(j['region_id']),
      kodeDesa: (j['kode_desa'] ?? '').toString(),
      nama: j['nama'].toString(),
      tersedia: j['tersedia'] == true && j['indeks'] != null,
      indeks: j['indeks'] == null ? null : toInt(j['indeks']),
      kategori: j['kategori']?.toString(),
      kategoriLabel: j['kategori_label']?.toString(),
      jumlahKejadian: toInt(j['jumlah_kejadian']),
      rincianKeparahan: {for (final e in rincian.entries) e.key: toInt(e.value)},
      faktor: ((j['faktor'] ?? []) as List).map((f) => KerawananFaktor.fromJson(Map<String, dynamic>.from(f))).toList(),
    );
  }
}

class LegendaItem {
  final String kategori;
  final String label;
  final int min;
  final int maks;
  LegendaItem({required this.kategori, required this.label, required this.min, required this.maks});

  factory LegendaItem.fromJson(Map<String, dynamic> j) => LegendaItem(
        kategori: j['kategori'].toString(),
        label: j['label'].toString(),
        min: toInt(j['min']),
        maks: toInt(j['maks']),
      );
}

class KejadianTitik {
  final int? regionId;
  final String jenis;
  final LatLng point;
  final DateTime? waktu;
  KejadianTitik({this.regionId, required this.jenis, required this.point, this.waktu});

  factory KejadianTitik.fromJson(Map<String, dynamic> j) => KejadianTitik(
        regionId: j['region_id'] == null ? null : toInt(j['region_id']),
        jenis: (j['jenis'] ?? '').toString(),
        point: LatLng(toDouble(j['latitude']), toDouble(j['longitude'])),
        waktu: parseDate(j['waktu']),
      );
}

/// Hasil analisis satu jenis kerawanan dari backend.
class KerawananJenis {
  final String label;
  final int jendelaHari;
  final List<LegendaItem> legenda;
  final Map<int, KerawananDesa> desaById;
  final List<KejadianTitik> kejadian;

  KerawananJenis({
    required this.label,
    required this.jendelaHari,
    required this.legenda,
    required this.desaById,
    required this.kejadian,
  });

  factory KerawananJenis.fromJson(Map<String, dynamic> j) {
    final desa = ((j['desa'] ?? []) as List).map((d) => KerawananDesa.fromJson(Map<String, dynamic>.from(d)));
    return KerawananJenis(
      label: (j['label'] ?? '').toString(),
      jendelaHari: toInt(j['jendela_hari']),
      legenda: ((j['legenda'] ?? []) as List).map((l) => LegendaItem.fromJson(Map<String, dynamic>.from(l))).toList(),
      desaById: {for (final d in desa) d.regionId: d},
      kejadian: ((j['kejadian'] ?? []) as List).map((k) => KejadianTitik.fromJson(Map<String, dynamic>.from(k))).toList(),
    );
  }
}

class KerawananData {
  final DateTime? diperbaruiPada;
  final Map<JenisKerawanan, KerawananJenis> jenis;
  KerawananData({this.diperbaruiPada, required this.jenis});

  factory KerawananData.fromJson(Map<String, dynamic> j) {
    final raw = j['jenis'] is Map ? Map<String, dynamic>.from(j['jenis']) : const <String, dynamic>{};
    return KerawananData(
      diperbaruiPada: parseDate(j['diperbarui_pada']),
      jenis: {
        for (final k in JenisKerawanan.values)
          if (raw[k.kode] is Map) k: KerawananJenis.fromJson(Map<String, dynamic>.from(raw[k.kode])),
      },
    );
  }
}
