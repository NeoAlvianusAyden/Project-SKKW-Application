import 'package:apk_warga/core/theme.dart';
import 'package:apk_warga/models/region.dart';
import 'package:apk_warga/models/report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Skala RSI', () {
    expect(SkkwColors.riskLabel(10), 'Aman');
    expect(SkkwColors.riskLabel(40), 'Sedang');
    expect(SkkwColors.riskLabel(65), 'Tinggi');
    expect(SkkwColors.riskLabel(85), 'Kritis');
  });

  test('Region.fromJson: boundary [lat, lng] & angka berbentuk string', () {
    final r = Region.fromJson({
      'id': 1,
      'name': 'Sobokerto',
      'latitude': '-7.5310000',
      'longitude': '110.7580000',
      'boundary': [
        [-7.53, 110.75],
        ['-7.54', '110.76'],
        [-7.52, 110.77],
      ],
      'risk_score': '72',
      'risk_status': 'TINGGI',
    });
    expect(r.center.latitude, -7.531);
    expect(r.boundary[1].longitude, 110.76);
    expect(r.riskScore, 72);
    expect(r.riskStatus, 'tinggi');
  });

  test('Status laporan backend → label', () {
    expect(ReportStatus.from('pending').label, 'Terkirim');
    expect(ReportStatus.from('assigned').label, 'Diproses');
    expect(ReportStatus.from('resolved').label, 'Selesai');
  });
}
