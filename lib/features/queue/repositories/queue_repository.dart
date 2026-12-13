import 'package:maternal_health_care/models.dart';
import 'package:maternal_health_care/api/api_client.dart';

class QueueRepository {
  QueueRepository(this.api);
  final ApiClient api;
  Future<QueueJourney?> active() async {
    try {
      final body = await api.request('GET', '/api/queue/me/journeys/active');
      return parseResponse<QueueJourney>(
        () => QueueJourney.fromJson(jsonObject(jsonObject(body)['data'])),
      );
    } on ApiException catch (error) {
      if (error.status == 404 && error.code == 'ACTIVE_JOURNEY_NOT_FOUND') {
        return null;
      }
      rethrow;
    }
  }
}
