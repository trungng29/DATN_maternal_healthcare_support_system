import '../../../core/network/api_client.dart';
import '../../../core/network/json_response.dart';
import '../models/appointment.dart';
import '../models/booking.dart';

class BookingRepository {
  BookingRepository(this.api);
  final ApiClient api;
  List<T> _items<T>(dynamic body, T Function(Map<String, dynamic>) parse) =>
      parseResponse(() {
        final values = body is List
            ? body
            : jsonObject(body)['data'] ?? jsonObject(body)['items'];
        return (values as List)
            .map((value) => parse(jsonObject(value)))
            .toList();
      });

  Future<List<BookingService>> services() async {
    final rows = <BookingService>[];
    var page = 1;
    while (true) {
      final raw = await api.request(
        'GET',
        '/api/catalog/services',
        authenticated: false,
        query: {'limit': 100, 'page': page},
      );
      rows.addAll(_items(raw, BookingService.fromJson));
      final meta = bookingObject(jsonObject(raw)['meta']);
      if (page * 100 >= (meta['total'] as int? ?? rows.length)) break;
      page++;
    }
    return rows;
  }

  Future<List<BookingSpecialty>> specialties() async => _items(
    await api.request(
      'GET',
      '/api/doctors/specialties',
      authenticated: false,
      query: {'limit': 100},
    ),
    BookingSpecialty.fromJson,
  );
  Future<List<BookingDoctor>> doctors(String specialtyId) async => _items(
    await api.request(
      'GET',
      '/api/doctors',
      authenticated: false,
      query: {'limit': 100, 'specialtyId': specialtyId},
    ),
    BookingDoctor.fromJson,
  );

  Future<List<BookingSlot>> slots({
    required String serviceId,
    required BookingMode mode,
    required String date,
    String? doctorId,
  }) async => _items(
    await api.request(
      'GET',
      '/api/appointment/bookable-slots',
      query: {
        'serviceId': serviceId,
        'selectionMode': mode.apiValue,
        'from': '${date}T00:00:00+07:00',
        'to': '${date}T23:59:59+07:00',
        'limit': 50,
        if (mode == BookingMode.doctor) 'requestedDoctorId': doctorId,
        if (mode == BookingMode.rank) 'requestedRankCode': 'BASIC',
      },
    ),
    BookingSlot.fromJson,
  );

  Future<BookingQuote> quote(String serviceId, String rank, DateTime at) async {
    final raw = await api.request(
      'GET',
      '/api/catalog/services/$serviceId/estimate',
      authenticated: false,
      query: {
        'doctorRankCode': rank,
        'at': at.toUtc().toIso8601String(),
        'currency': 'VND',
      },
    );
    return parseResponse(
      () => BookingQuote.fromJson(jsonObject(jsonObject(raw)['data'])),
    );
  }

  Future<BookingHold> hold({
    required String serviceId,
    required BookingMode mode,
    required BookingSlot slot,
    required String key,
    String? doctorId,
  }) async {
    final raw = await api.request(
      'POST',
      '/api/appointment/slot-holds',
      headers: {'Idempotency-Key': key},
      data: {
        'serviceId': serviceId,
        'selectionMode': mode.apiValue,
        if (mode == BookingMode.doctor)
          'requestedDoctorId': slot.doctorId ?? doctorId,
        if (mode == BookingMode.rank) 'requestedRankCode': slot.rank ?? 'BASIC',
        'startAt': slot.startAt.toUtc().toIso8601String(),
        'endAt': slot.endAt.toUtc().toIso8601String(),
      },
    );
    return parseResponse(() => BookingHold.fromJson(jsonObject(raw)));
  }

  Future<Appointment> book(
    String holdId,
    String notes,
    String key, {
    bool pretermResearchConsent = false,
  }) async {
    final raw = await api.request(
      'POST',
      '/api/appointment/appointments',
      headers: {'Idempotency-Key': key},
      data: {
        'holdId': holdId,
        'channel': 'ONLINE',
        if (notes.trim().isNotEmpty) 'reasonForVisit': notes.trim(),
        if (pretermResearchConsent) 'pretermResearchConsent': true,
      },
    );
    return parseResponse(() => Appointment.fromJson(jsonObject(raw)));
  }

  Future<void> release(String holdId) async {
    await api.request('DELETE', '/api/appointment/slot-holds/$holdId');
  }
}
