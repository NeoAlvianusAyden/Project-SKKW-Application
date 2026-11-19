import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:apk_warga/core/utils.dart';

void main() {
  // Kotak kasar di sekitar Ngemplak; cukup untuk menguji logika titik-dalam-poligon
  final kotak = [
    const LatLng(-7.534, 110.710),
    const LatLng(-7.534, 110.816),
    const LatLng(-7.481, 110.816),
    const LatLng(-7.481, 110.710),
  ];

  test('titik di pusat Ngemplak berada di dalam poligon', () {
    expect(titikDalamPoligon(const LatLng(-7.5124, 110.7627), kotak), isTrue);
  });

  test('titik di Boyolali kota berada di luar poligon', () {
    expect(titikDalamPoligon(const LatLng(-7.5, 110.6), kotak), isFalse);
  });
}
