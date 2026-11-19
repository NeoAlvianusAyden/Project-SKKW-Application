import 'package:latlong2/latlong.dart';
import '../core/utils.dart';

class Region {
  final int id;
  final String name;
  final LatLng center;
  final List<LatLng> boundary;
  final int riskScore;
  final String riskStatus;
  final String? dominantIssue;
  // Kejadian tinggi & SOS aktif dalam 24 jam terakhir (sama dengan peta web admin)
  final int daruratKejadian;
  final int daruratSos;

  Region({
    required this.id,
    required this.name,
    required this.center,
    required this.boundary,
    required this.riskScore,
    required this.riskStatus,
    this.dominantIssue,
    this.daruratKejadian = 0,
    this.daruratSos = 0,
  });

  bool get darurat => daruratKejadian + daruratSos > 0;

  factory Region.fromJson(Map<String, dynamic> j) {
    // boundary dari backend = [[lat, lng], ...] (bukan GeoJSON)
    final raw = j['boundary'];
    final points = <LatLng>[];
    if (raw is List) {
      for (final p in raw) {
        if (p is List && p.length >= 2) points.add(LatLng(toDouble(p[0]), toDouble(p[1])));
      }
    }
    final darurat = j['darurat'] is Map ? Map<String, dynamic>.from(j['darurat']) : const <String, dynamic>{};
    return Region(
      id: toInt(j['id']),
      name: j['name'].toString(),
      center: LatLng(toDouble(j['latitude']), toDouble(j['longitude'])),
      boundary: points,
      riskScore: toInt(j['risk_score']),
      riskStatus: (j['risk_status'] ?? '').toString().toLowerCase(),
      dominantIssue: j['dominant_issue']?.toString(),
      daruratKejadian: toInt(darurat['kejadian']),
      daruratSos: toInt(darurat['sos']),
    );
  }
}

class Landmark {
  final String name;
  final String category;
  final LatLng point;
  final String? description;

  Landmark({required this.name, required this.category, required this.point, this.description});

  factory Landmark.fromJson(Map<String, dynamic> j) => Landmark(
        name: j['name'].toString(),
        category: (j['category'] ?? '').toString(),
        point: LatLng(toDouble(j['latitude']), toDouble(j['longitude'])),
        description: j['description']?.toString(),
      );
}

class MapData {
  final List<Region> regions;
  final List<Landmark> landmarks;
  MapData(this.regions, this.landmarks);
}
