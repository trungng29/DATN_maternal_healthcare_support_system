import '../../../core/network/api_client.dart';
import '../../../core/network/json_response.dart';
import '../models/app_notice.dart';

class NotificationRepository {
  NotificationRepository(this.api);
  final ApiClient api;
  Future<InboxPage> list({int page = 1}) async {
    final response = await api.request(
      'GET',
      '/api/notifications/in-app',
      query: {'page': page},
    );
    return parseResponse(() => InboxPage.fromJson(jsonObject(response)));
  }

  Future<int> unreadCount() async {
    final response = await api.request(
      'GET',
      '/api/notifications/in-app/unread-count',
    );
    return parseResponse(() => jsonObject(response)['count'] as int);
  }

  Future<void> read(String id) async {
    await api.request('POST', '/api/notifications/in-app/$id/read');
  }

  Future<void> readAll() async {
    await api.request('POST', '/api/notifications/in-app/read-all');
  }

  Future<String> registerDevice({
    required String installationId,
    required String token,
    required String platform,
  }) async {
    final response = await api.request(
      'PUT',
      '/api/notifications/devices/$installationId',
      // Binding is serialized with session cleanup. Do not recursively start a
      // refresh that could wait for that same cleanup queue on refresh rejection.
      retryUnauthorized: false,
      data: {'token': token, 'platform': platform},
    );
    return parseResponse(() => jsonObject(response)['bindingId'] as String);
  }

  Future<void> removeDevice(String installationId) async {
    await api.request(
      'DELETE',
      '/api/notifications/devices/$installationId',
      retryUnauthorized: false,
    );
  }
}
