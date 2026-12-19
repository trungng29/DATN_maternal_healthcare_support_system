import '../../../core/network/api_client.dart';
import '../../../core/network/json_response.dart';
import '../models/invoice.dart';

class InvoicePage {
  const InvoicePage(this.items, this.nextCursor);
  final List<Invoice> items;
  final String? nextCursor;
}

class BillingRepository {
  BillingRepository(this.api);
  final ApiClient api;
  Future<List<Invoice>> forVisit({
    required String appointmentId,
    required String patientId,
    String? encounterId,
  }) async {
    final byId = <String, Invoice>{};
    final cursors = <String>{};
    String? cursor;
    do {
      final page = await list(appointmentId: appointmentId, cursor: cursor);
      for (final bill in page.items) {
        if (bill.appointmentId != appointmentId ||
            bill.patientId != patientId) {
          continue;
        }
        if (bill.encounterId != null &&
            encounterId != null &&
            bill.encounterId != encounterId) {
          continue;
        }
        byId[bill.id] = bill;
      }
      cursor = page.nextCursor;
      if (cursor != null && !cursors.add(cursor)) {
        throw const FormatException('Repeated invoice cursor');
      }
    } while (cursor != null);
    return byId.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<InvoicePage> list({
    String? status,
    String? cursor,
    String? appointmentId,
    int limit = 20,
  }) async {
    final response = await api.request(
      'GET',
      '/api/billing/invoices',
      query: {
        'limit': limit,
        'status': ?status,
        'cursor': ?cursor,
        'appointmentId': ?appointmentId,
      },
    );
    return parseResponse(() {
      final json = jsonObject(response);
      return InvoicePage(
        (json['items'] as List)
            .map((item) => Invoice.fromJson(jsonObject(item)))
            .toList(),
        json['nextPageToken'] as String?,
      );
    });
  }

  Future<Invoice> detail(String id) async {
    final response = await api.request('GET', '/api/billing/invoices/$id');
    return parseResponse(() => Invoice.fromJson(jsonObject(response)));
  }
}
