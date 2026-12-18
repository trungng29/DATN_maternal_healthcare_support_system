import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';

import 'fake_api.dart';

enum HomeScenario {
  first,
  returning,
  scheduled,
  waiting,
  called,
  completed,
  reassigned,
  combined,
  unavailable,
  completedWithoutDoses,
}

/// Isolated API responses for both the widget suite and the Android preview.
class HomeScenarios {
  final fake = FakeApi(persisted: true);
  HomeScenario scenario = HomeScenario.first;
  final DateTime now;

  HomeScenarios({DateTime? instant}) : now = instant ?? DateTime.now() {
    fake.overrides['/api/notifications/in-app/unread-count'] = (_) =>
        reply({'count': 2});
    fake.overrides['/api/appointment/appointments'] = (request) {
      final status = request.queryParameters['status'];
      if (scenario == HomeScenario.unavailable && status == 'COMPLETED') {
        return reply({'message': 'History unavailable'}, 503);
      }
      final records = [
        if ([
          HomeScenario.scheduled,
          HomeScenario.combined,
          HomeScenario.unavailable,
        ].contains(scenario))
          visit('next', 'BOOKED', 1),
        if (scenario == HomeScenario.reassigned)
          visit('next', 'REASSIGNMENT_REQUIRED', 1),
        if (scenario == HomeScenario.returning) visit('past', 'COMPLETED', -6),
        if ([
          HomeScenario.completed,
          HomeScenario.combined,
          HomeScenario.completedWithoutDoses,
        ].contains(scenario))
          visit('today', 'COMPLETED', 0),
      ];
      return reply({
        'items': records
            .where((item) => status == null || item['status'] == status)
            .toList(),
        'nextPageToken': null,
      });
    };
    fake.overrides['/api/doctors/doctor'] = (_) =>
        reply({'displayName': 'BS. Trần Mai'});
    fake.overrides['/api/appointment/appointments/past'] = (_) =>
        reply(visit('past', 'COMPLETED', -6));
    fake.overrides['/api/appointment/appointments/next'] = (_) =>
        reply(visit('next', 'BOOKED', 1));
    fake.overrides['/api/queue/me/journeys/active'] = (_) {
      if (!atClinic) return reply({'message': 'ACTIVE_JOURNEY_NOT_FOUND'}, 404);
      final called = scenario == HomeScenario.called;
      return reply({
        'data': {
          'id': 'visit',
          'appointmentId': 'current',
          'state': 'JOURNEY_STATE_ACTIVE',
          'version': called ? 2 : 1,
          'tickets': [
            {
              'id': 'ticket',
              'state': called ? 'TICKET_STATE_CALLED' : 'TICKET_STATE_WAITING',
              'ticketCode': '201-02',
              'roomCode': 'P.201',
              'stageCode': 'CONSULTATION',
              'version': called ? 2 : 1,
              'enqueuedAt': stamp(14, 35),
              if (called) 'calledAt': stamp(14, 49),
            },
          ],
        },
      });
    };
    fake.overrides['/api/billing/invoices'] = (_) => reply({
      'items': [if (atClinic) invoiceBody()],
      'nextPageToken': null,
    });
    fake.overrides[HealthRepository.schedules] = (_) => reply({
      'data': [
        if (scenario == HomeScenario.completed ||
            scenario == HomeScenario.combined)
          for (final id in ['a', 'b'])
            {
              'prescriptionItemId': id,
              'startDate': dateOnly(clinicTime(now)),
              'endDate': dateOnly(clinicTime(now)),
              'times': ['08:00', '14:00', '23:55'],
            },
      ],
    });
    fake.overrides['/api/prescriptions'] = (_) => reply({
      'data': [
        {
          'patientId': patientBody()['id'],
          'status': 'ISSUED',
          'items': [
            for (final id in ['a', 'b'])
              {
                'id': id,
                'medicationName': 'Thuốc minh họa ${id.toUpperCase()}',
              },
          ],
        },
      ],
    });
  }

  bool get atClinic =>
      scenario == HomeScenario.waiting || scenario == HomeScenario.called;
  Map<String, int> stamp(int hour, int minute) => {
    'seconds':
        clinicMidnight(now)
            .add(Duration(hours: hour, minutes: minute))
            .millisecondsSinceEpoch ~/
        1000,
  };

  Map<String, dynamic> visit(String id, String status, int days) {
    final start = clinicMidnight(now).add(Duration(days: days, hours: 15));
    return appointmentBody(id: id, status: status)
      ..['appointmentCode'] = 'APT-DEMO-001'
      ..['assignedDoctorId'] = 'doctor'
      ..['roomName'] = 'Phòng 201'
      ..['pricing'] = {'serviceName': 'Khám thai định kỳ'}
      ..['startAt'] = start.toIso8601String()
      ..['endAt'] = start.add(const Duration(minutes: 30)).toIso8601String();
  }

  Future<void> change(AppStore store, HomeScenario value) async {
    scenario = value;
    await Future.wait([
      store.loadUpcoming(),
      store.refreshQueue(),
      store.today.reload(store.patient!.id),
    ]);
  }
}
