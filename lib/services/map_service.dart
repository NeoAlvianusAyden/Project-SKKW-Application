import '../core/api_client.dart';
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
}
