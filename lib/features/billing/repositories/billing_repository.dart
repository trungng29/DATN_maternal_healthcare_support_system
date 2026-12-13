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
  Future<InvoicePage> list({
    String? status,
    String? cursor,
    int limit = 20,
  }) async {
    final response = await api.request(
      'GET',
      '/api/billing/invoices',
      query: {'limit': limit, 'status': ?status, 'cursor': ?cursor},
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
