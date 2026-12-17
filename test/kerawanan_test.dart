import 'package:apk_warga/core/theme.dart';
import 'package:apk_warga/models/kerawanan.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _jenis(String kode, {int? indeks, String? kategori}) => {
      'jenis': kode,
      'label': 'Kerawanan $kode',
      'jendela_hari': 90,
      'legenda': [
        {'kategori': 'rendah', 'label': 'Rendah', 'min': 0, 'maks': 24},
        {'kategori': 'sangat_tinggi', 'label': 'Sangat Tinggi', 'min': 75, 'maks': 100},
      ],
      'desa': [
        {
          'region_id': 1,
          'kode_desa': 'dibal',
          'nama': 'Dibal',
          'tersedia': indeks != null,
          'indeks': indeks,
          'kategori': kategori,
          'kategori_label': kategori,
          'jumlah_kejadian': 2,
          'rincian_keparahan': {'Tinggi': 1, 'Sedang': 1},
          'faktor': [
            {'nama': 'Curah hujan terkini', 'nilai': null, 'satuan': 'mm', 'keterangan': 'Belum ada data cuaca terbaru'},
            {'nama': 'Kejadian', 'nilai': 12.5, 'satuan': null, 'keterangan': ''},
          ],
        }
      ],
      'kejadian': [
        {'region_id': 1, 'jenis': 'Banjir', 'latitude': -7.55, 'longitude': 110.85, 'waktu': '2026-12-12T08:00:00+00:00'}
      ],
    };

void main() {
  test('KerawananData memetakan dua jenis sesuai respons backend', () {
    final data = KerawananData.fromJson({
      'diperbarui_pada': '2026-12-12T10:00:00+00:00',
      'jenis': {
        'banjir': _jenis('banjir'),
        'kriminalitas': _jenis('kriminalitas', indeks: 53, kategori: 'tinggi'),
      },
    });

    expect(data.diperbaruiPada, isNotNull);
    final krim = data.jenis[JenisKerawanan.kriminalitas]!;
    expect(krim.desaById[1]!.indeks, 53);
    expect(krim.desaById[1]!.kategori, 'tinggi');
    expect(krim.desaById[1]!.rincianKeparahan, {'Tinggi': 1, 'Sedang': 1});
    expect(krim.legenda.length, 2);
    expect(krim.kejadian.single.point.latitude, -7.55);

    // desa tanpa indeks = belum tersedia (abu-abu), bukan nol
    final banjir = data.jenis[JenisKerawanan.banjir]!.desaById[1]!;
    expect(banjir.tersedia, isFalse);
    expect(banjir.indeks, isNull);
    expect(SkkwColors.kerawananColor(banjir.kategori), SkkwColors.kerawananKosong);
  });

  test('faktor tanpa nilai tidak ditampilkan sebagai angka', () {
    final d = KerawananData.fromJson({
      'jenis': {'banjir': _jenis('banjir', indeks: 10, kategori: 'rendah')},
    }).jenis[JenisKerawanan.banjir]!.desaById[1]!;

    expect(d.faktor[0].nilaiTeks, isNull);
    expect(d.faktor[1].nilaiTeks, '12,5');
  });

  test('warna mengikuti kategori dari backend', () {
    expect(SkkwColors.kerawananColor('rendah'), SkkwColors.kerawananRendah);
    expect(SkkwColors.kerawananColor('sedang'), SkkwColors.kerawananSedang);
    expect(SkkwColors.kerawananColor('tinggi'), SkkwColors.kerawananTinggi);
    expect(SkkwColors.kerawananColor('sangat_tinggi'), SkkwColors.kerawananSangatTinggi);
    expect(SkkwColors.kerawananColor(null), SkkwColors.kerawananKosong);
  });
}
