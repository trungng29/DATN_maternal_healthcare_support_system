import 'dart:typed_data';

import '../../../api/api_client.dart';
import '../../../app_data.dart';

typedef Json = Map<String, dynamic>;
List<Json> rows(dynamic value) => (value as List).map(jsonObject).toList();

class VisitDocument {
  const VisitDocument(this.name, this.path, {this.id, this.report = false});
  final String name, path;
  final String? id;
  final bool report;
}

class VisitData {
  Json? encounter;
  final files = <VisitDocument>[];
  final errors = <String, String>{};
  final prescriptions = <Json>[];
  final supersededIds = <String>{};
  bool isReplaced(Json rx) =>
      supersededIds.contains(rx['id'] ?? rx['prescriptionId']);
  final plans = <Json>[];
  final serviceNames = <String, String>{};
  final schedules = <String, Json>{};
  bool get schedulesAvailable => !errors.containsKey('Lịch dùng thuốc');
  Future<void> loadPart(String label, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      errors[label] = healthError(e);
    }
  }
}

String healthError(Object e) => switch (e) {
  ApiException(status: 403) => 'Bạn không có quyền xem dữ liệu này.',
  ApiException(status: 404) => 'Nội dung chưa được công bố.',
  ApiException(status: 409) => 'Dữ liệu vừa thay đổi. Vui lòng tải lại.',
  _ => 'Không tải được dữ liệu. Vui lòng thử lại.',
};

typedef MedicationSlot = ({String start, String end, String time, String name});

List<({String time, String name})> dosesOn(
  List<MedicationSlot> slots,
  String day,
) {
  final items = [
    for (final slot in slots)
      if (slot.start.compareTo(day) <= 0 &&
          slot.end.compareTo(day) >= 0 &&
          RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(slot.time))
        (time: slot.time, name: slot.name),
  ];
  return items..sort((a, b) => a.time.compareTo(b.time));
}

class HealthRepository {
  HealthRepository(this.api);
  final ApiClient api;
  static const schedules = '/api/prescriptions/medication-schedules/me';
  Future<Json> _get(String path, {Map<String, dynamic>? query}) async =>
      jsonObject(await api.request('GET', path, query: query));
  Future<String?> _encounterId(Appointment appointment) async {
    if (appointment.encounterId?.isNotEmpty == true) {
      return appointment.encounterId;
    }
    var page = 1, received = 0;
    final seen = <String>{};
    while (true) {
      final body = await _get(
        '/api/medical-records/encounters',
        query: {'appointmentId': appointment.id, 'limit': 100, 'page': page++},
      );
      final entries = rows(body['data']);
      for (final entry in entries) {
        if (entry['appointmentId'] == appointment.id) {
          return entry['id'] as String;
        }
        if (!seen.add(entry['id'] as String)) throw const FormatException();
      }
      received += entries.length;
      if (received >= (body['total'] as int? ?? received)) return null;
      if (entries.isEmpty) throw const FormatException();
    }
  }

  Future<List<({String time, String name})>> dosesForDay(
    String patientId,
    String day,
  ) async => dosesOn(await medicationPlan(patientId, day), day);

  Future<List<MedicationSlot>> medicationPlan(
    String patientId,
    String day,
  ) async {
    final current = rows((await _get(schedules))['data'])
        .where((item) => (item['endDate'] as String).compareTo(day) >= 0)
        .toList();
    if (current.isEmpty) return [];
    final prescriptions = rows((await _get('/api/prescriptions'))['data']);
    final medicines = {
      for (final rx in prescriptions)
        if (rx['patientId'] == patientId && rx['status'] == 'ISSUED')
          for (final item in rows(rx['items']))
            item['id']: item['medicationName'] as String,
    };
    return [
      for (final schedule in current)
        if (medicines[schedule['prescriptionItemId']] case final name?)
          for (final time in List<String>.from(schedule['times']))
            (
              time: time,
              name: name,
              start: schedule['startDate'] as String,
              end: schedule['endDate'] as String,
            ),
    ];
  }

  Future<VisitData?> visit(Appointment appointment, String patientId) async {
    final id = await _encounterId(appointment);
    if (id == null) return null;
    final key = Uri.encodeComponent(id), data = VisitData();
    final encounter = jsonObject(
      (await _get('/api/medical-records/encounters/$key'))['data'],
    );
    if (encounter['id'] != id ||
        encounter['appointmentId'] != appointment.id ||
        encounter['patientId'] != null && encounter['patientId'] != patientId) {
      throw const ApiException('Không có quyền xem.', status: 403);
    }
    data.encounter = encounter;
    final serviceIds = rows(encounter['orders'] ?? [])
        .map((order) => order['catalogServiceId'])
        .whereType<String>()
        .toSet();
    await Future.wait([
      for (final serviceId in serviceIds) _loadOrderName(data, serviceId),
      data.loadPart('Kế hoạch chăm sóc', () async {
        try {
          final plans = rows(
            (await _get(
              '/api/treatment-plans',
              query: {'encounterId': id},
            ))['data'],
          );
          data.plans.addAll(
            plans.where(
              (plan) =>
                  plan['sourceEncounterId'] == id &&
                  plan['patientId'] == patientId &&
                  const ['ACTIVE', 'COMPLETED'].contains(plan['status']),
            ),
          );
        } on ApiException catch (e) {
          if (e.status != 404) rethrow;
        }
      }),
      data.loadPart('Phiếu kết quả', () async {
        try {
          final body = await _get('/api/documents/encounter-reports/$key');
          if (body['data'] == null) return;
          final report = jsonObject(body['data']);
          if ((report['encounterId'] != null && report['encounterId'] != id) ||
              (report['patientId'] != null &&
                  report['patientId'] != patientId)) {
            return;
          }
          final doc = report['documentId'] as String;
          data.files.insert(
            0,
            VisitDocument(
              'Phiếu kết quả khám bệnh',
              '/api/documents/${Uri.encodeComponent(doc)}/content',
              report: true,
            ),
          );
        } on ApiException catch (e) {
          if (e.status != 404) rethrow;
        }
      }),
      data.loadPart('Kết quả cận lâm sàng', () async {
        final path = '/api/documents/clinical-results/$key';
        final files = rows((await _get(path))['data']);
        for (final file in files) {
          if ((file['encounterId'] != null && file['encounterId'] != id) ||
              (file['patientId'] != null && file['patientId'] != patientId)) {
            continue;
          }
          data.files.add(
            VisitDocument(
              file['fileName'] as String? ?? 'Kết quả cận lâm sàng',
              '$path/${Uri.encodeComponent(file['id'] as String)}/content',
              id: file['id'] as String,
            ),
          );
        }
      }),
      data.loadPart('Đơn thuốc', () async {
        final list = rows(
          (await _get(
            '/api/prescriptions',
            query: {'encounterId': id},
          ))['data'],
        );
        data.prescriptions.addAll(
          list.where(
            (p) =>
                p['encounterId'] == id &&
                p['patientId'] == patientId &&
                ['ISSUED', 'CANCELLED'].contains(p['status']),
          ),
        );
        data.supersededIds.addAll(
          data.prescriptions
              .map((p) => p['supersedesPrescriptionId'])
              .whereType<String>(),
        );
        final ids = {
          for (final p in data.prescriptions)
            if (p['status'] == 'ISSUED' && !data.isReplaced(p))
              for (final med in rows(p['items'])) med['id'],
        };
        if (ids.isNotEmpty) {
          await data.loadPart('Lịch dùng thuốc', () async {
            for (final record in rows((await _get(schedules))['data'])) {
              final item = record['prescriptionItemId'] as String;
              if (ids.contains(item)) data.schedules[item] = record;
            }
          });
        }
      }),
    ]);
    return data;
  }

  Future<void> _loadOrderName(VisitData data, String id) async {
    try {
      final response = await _get(
        '/api/catalog/services/${Uri.encodeComponent(id)}',
      );
      final service = response['data'] == null
          ? response
          : jsonObject(response['data']);
      final name = (service['name'] ?? service['displayName']) as String?;
      if (name != null && name.trim().isNotEmpty) {
        data.serviceNames[id] = name.trim();
      }
    } catch (_) {
      // Preserve the order and any document even if its catalog entry is gone.
    }
  }

  Future<Uint8List> content(VisitDocument doc) async {
    final raw = await api.request(
      'GET',
      doc.path,
      binary: true,
      query: doc.report ? {'format': 'pdf'} : null,
      headers: {'Accept': 'application/pdf,image/*'},
    );
    if (raw is! List<int> || raw.isEmpty) throw const FormatException();
    return raw is Uint8List ? raw : Uint8List.fromList(raw);
  }

  Future<void> schedule(
    String item, {
    required DateTime start,
    DateTime? end,
    required List<String> times,
    required int version,
  }) async {
    await api.request(
      'PUT',
      '$schedules/${Uri.encodeComponent(item)}',
      data: {
        'startDate': dateOnly(start),
        if (end != null) 'endDate': dateOnly(end),
        'times': times,
        'expectedVersion': version,
      },
    );
  }

  Future<void> removeSchedule(String item, int version) async {
    await api.request(
      'DELETE',
      '$schedules/${Uri.encodeComponent(item)}',
      headers: {'If-Match': '$version'},
    );
  }
}
