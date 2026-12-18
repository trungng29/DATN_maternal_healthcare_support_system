import 'package:maternal_health_care/models.dart';
import 'package:maternal_health_care/api/api_client.dart';

class AppointmentPage {
  const AppointmentPage(this.items, this.nextCursor);
  final List<Appointment> items;
  final String? nextCursor;
}

class AppointmentRepository {
  AppointmentRepository(this.api);
  final ApiClient api;
  final Map<String, Future<String>> _doctorNames = {};
  final Map<String, Map<String, String>> _specialties = {};
  void clearCache() {
    _doctorNames.clear();
    _specialties.clear();
  }

  Future<String> _doctorName(String id) async {
    try {
      final body = jsonObject(await api.request('GET', '/api/doctors/$id'));
      final doctor = body['data'] is Map ? jsonObject(body['data']) : body;
      _specialties[id] = {
        for (final item in doctor['specialties'] as List? ?? [])
          if (item is Map && item['id'] is String && item['name'] is String)
            item['id'] as String: item['name'] as String,
      };
      final profile = doctor['profile'] is Map
          ? jsonObject(doctor['profile'])
          : null;
      return doctor['displayName'] as String? ??
          profile?['fullName'] as String? ??
          doctor['fullName'] as String? ??
          'Chưa có thông tin bác sĩ';
    } on ApiException {
      _doctorNames.remove(id);
      return 'Chưa có thông tin bác sĩ';
    }
  }

  Future<Appointment> _hydrate(Appointment item) async {
    final id = item.doctorId;
    if (id == null) return item;
    final name = await (_doctorNames[id] ??= _doctorName(id));
    return item.withDoctor(
      name,
      specialtyName: _specialties[id]?[item.specialtyId],
    );
  }

  Future<AppointmentPage> list({
    String? status,
    String? cursor,
    DateTime? from,
    DateTime? to,
    int limit = 20,
    bool hydrate = true,
  }) async {
    final body = await api.request(
      'GET',
      '/api/appointment/appointments',
      query: {
        'limit': limit,
        'status': ?status,
        'cursor': ?cursor,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
    );
    final page = parseResponse(() {
      final json = jsonObject(body);
      return AppointmentPage(
        (json['items'] as List)
            .map((value) => Appointment.fromJson(jsonObject(value)))
            .toList(),
        json['nextPageToken'] as String?,
      );
    });
    if (!hydrate) return page;
    return AppointmentPage(
      await Future.wait(page.items.map(_hydrate)),
      page.nextCursor,
    );
  }

  Future<Appointment> detail(String id) async {
    final body = await api.request('GET', '/api/appointment/appointments/$id');
    return _hydrate(
      parseResponse(() => Appointment.fromJson(jsonObject(body))),
    );
  }

  Future<Appointment?> latestCompleted() async {
    String? cursor;
    Appointment? latest;
    final seen = <String>{};
    do {
      final page = await list(
        status: 'COMPLETED',
        limit: 100,
        cursor: cursor,
        hydrate: false,
      );
      for (final item in page.items) {
        if (item.status == AppointmentStatus.completed &&
            (latest == null || item.startAt.isAfter(latest.startAt))) {
          latest = item;
        }
      }
      cursor = page.nextCursor;
      if (cursor != null && !seen.add(cursor)) {
        throw StateError('Repeated appointment cursor');
      }
    } while (cursor != null);
    return latest == null ? null : await _hydrate(latest);
  }

  Future<Appointment?> upcoming() async {
    final now = clinicMidnight(DateTime.now());
    final pages = await Future.wait([
      list(status: 'BOOKED', from: now, limit: 1),
      list(status: 'REASSIGNMENT_REQUIRED', from: now, limit: 1),
    ]);
    final candidates = pages.expand((page) => page.items).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return candidates.isEmpty ? null : candidates.first;
  }
}
