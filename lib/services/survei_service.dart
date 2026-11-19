import '../core/api_client.dart';

class SurveiService {
  SurveiService._();
  static final SurveiService instance = SurveiService._();

  Future<void> sendSurvey({
    required int regionId,
    required String name,
    required int keamanan,
    required int respon,
    required int petugas,
    required int transparansi,
    String? comment,
  }) async {
    await ApiClient.instance.dio.post('/public/survei', data: {
      'region_id': regionId,
      'respondent_name': name,
      'score_keamanan': keamanan,
      'score_respon': respon,
      'score_petugas': petugas,
      'score_transparansi': transparansi,
      'comment': ?comment,
    });
  }
}
