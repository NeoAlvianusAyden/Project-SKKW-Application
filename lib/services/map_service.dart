import '../core/api_client.dart';
import '../models/kerawanan.dart';
import '../models/region.dart';

class MapService {
  MapService._();
  static final MapService instance = MapService._();

  MapData? _cache;

  Future<MapData> load({bool refresh = false}) async {
    if (_cache != null && !refresh) return _cache!;
    final res = await ApiClient.instance.dio.get('/public/peta');
    final regions = ((res.data['regions'] ?? []) as List)
        .map((r) => Region.fromJson(Map<String, dynamic>.from(r)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final landmarks = ((res.data['landmarks'] ?? []) as List)
        .map((l) => Landmark.fromJson(Map<String, dynamic>.from(l)))
        .toList();
    return _cache = MapData(regions, landmarks);
  }

  KerawananData? _kerawananCache;

  /// Hasil analisis kerawanan dari backend (banjir & kriminalitas sekaligus, agar ganti filter tanpa memuat ulang).
  Future<KerawananData> loadKerawanan({bool refresh = false}) async {
    if (_kerawananCache != null && !refresh) return _kerawananCache!;
    final res = await ApiClient.instance.dio.get(
      '/public/peta/kerawanan',
      queryParameters: refresh ? {'segar': 1} : null,
    );
    return _kerawananCache = KerawananData.fromJson(Map<String, dynamic>.from(res.data));
  }
}
