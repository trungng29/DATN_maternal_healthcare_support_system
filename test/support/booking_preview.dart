// Android screenshot harness. Only the API and clock-dependent fixture data
// differ from the patient app. No scenario controls ship in lib/main.dart.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';
import 'package:maternal_health_care/main.dart' show MaternalHealthCareApp;

import 'booking_api.dart';
import 'fake_api.dart';

enum Preview {
  booking,
  booked,
  reassign,
  preparing,
  waiting,
  called,
  consultation,
  labWaiting,
  labCalled,
  imaging,
  served,
  skipped,
  voided,
  completed,
  cancelled,
  absent,
  unknown,
  pharmacy,
  inactive,
  empty,
  ticketUnknown,
  noRoom,
  queueFailure,
  appointmentFailure,
  changed,
  slotTaken,
  confirmFailed,
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final fixtures = BookingPreview();
  final store = AppStore(api: fixtures.fake.api, enablePush: false);
  runApp(
    Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (event.position.dx >= 10 || store.patient == null) return;
        // Tap a 32 dp band down the left edge to advance a scenario.
        final index = ((event.position.dy - 30) / 32).floor();
        if (index < 0 || index >= Preview.values.length) return;
        fixtures.scenario = Preview.values[index];
        store.liveUpdates.invalidate();
        unawaited(store.loadUpcoming());
        unawaited(store.loadAppointments());
        unawaited(store.refreshQueue());
        unawaited(store.today.reload(store.patient!.id));
      },
      child: MaternalHealthCareApp(store: store),
    ),
  );
}

class BookingPreview {
  final fake = FakeApi(persisted: true);
  final now = DateTime.now();
  Preview scenario = Preview.booking;
  bool created = false;
  Map<String, dynamic> hold = {};
  int get version => scenario.index + 1;
  DateTime time(int h, int m, [int days = 0]) =>
      clinicMidnight(now).add(Duration(days: days, hours: h, minutes: m));
  Map<String, int> stamp(int h, int m) => {
    'seconds': time(h, m).millisecondsSinceEpoch ~/ 1000,
  };
  String get status => switch (scenario) {
    Preview.booking || Preview.booked || Preview.changed => 'BOOKED',
    Preview.reassign => 'REASSIGNMENT_REQUIRED',
    Preview.completed => 'COMPLETED',
    Preview.cancelled => 'CANCELLED',
    Preview.absent => 'NO_SHOW',
    Preview.unknown => 'OTHER',
    Preview.consultation ||
    Preview.labWaiting ||
    Preview.labCalled ||
    Preview.imaging ||
    Preview.served ||
    Preview.pharmacy => 'IN_CLINICAL_CARE',
    _ => 'CHECKED_IN',
  };
  Map<String, dynamic> get appointment {
    final planned = ['REASSIGNMENT_REQUIRED', 'BOOKED'].contains(status);
    final booked = scenario == Preview.booking && created;
    final clinical = ['IN_CLINICAL_CARE', 'COMPLETED'].contains(status);
    final assigned = scenario != Preview.reassign;
    final hour = scenario == Preview.changed ? 15 : 9;
    return {
      ...appointmentBody(id: bookedAppointmentId, status: status),
      'appointmentCode': 'APT-DEMO-018',
      'pricing': {
        'serviceName': 'Khám thai định kỳ',
        'estimatedTotalMinor': 400000,
        'currency': 'VND',
      },
      'patientId': patientBody()['id'],
      'specialtyName': 'Sản khoa',
      'specialtyId': bookingSpecialtyId,
      'assignedDoctorId': assigned ? bookingDoctorId : null,
      'roomName': assigned ? 'Phòng khám Sản 201' : null,
      'channel': 'ONLINE',
      'selectionMode': booked ? hold['selectionMode'] : 'DOCTOR',
      'startAt': booked
          ? hold['startAt']
          : time(hour, 0, planned ? 1 : 0).toIso8601String(),
      'endAt': booked
          ? hold['endAt']
          : time(hour, 30, planned ? 1 : 0).toIso8601String(),
      'createdAt': time(16, 30, -1).toIso8601String(),
      'version': version,
      if (!booked) 'reasonForVisit': 'Khám thai theo hẹn',
      if (clinical || status == 'CHECKED_IN')
        'checkedInAt': time(8, 40).toIso8601String(),
      if (clinical) 'clinicalStartedAt': time(9, 0).toIso8601String(),
      if (scenario == Preview.completed) ...{
        'encounterId': 'record',
        'completedAt': time(9, 25).toIso8601String(),
      },
      if (scenario == Preview.cancelled) ...{
        'cancelledAt': time(7, 30).toIso8601String(),
        'cancellationReason': 'Người khám đề nghị đổi ngày khám.',
      },
    };
  }

  Map<String, dynamic> ticket(
    String state, [
    String stage = 'CONSULTATION',
    String room = 'P.201',
    int ordinal = 2,
  ]) {
    final consultation = stage == 'CONSULTATION';
    return {
      'id': stage,
      'ticketCode':
          '${room.substring(2)}-${ordinal.toString().padLeft(2, '0')}',
      'stageCode': stage,
      if (scenario != Preview.noRoom) 'roomCode': room,
      'ordinal': ordinal,
      'state': 'TICKET_STATE_$state',
      'version': version,
      'enqueuedAt': consultation ? stamp(8, 42) : stamp(9, 12),
      if (['CALLED', 'IN_SERVICE', 'COMPLETED', 'SKIPPED'].contains(state))
        'calledAt': consultation ? stamp(8, 58) : stamp(9, 16),
    };
  }

  List<Map<String, dynamic>> get tickets => switch (scenario) {
    Preview.preparing => [],
    Preview.waiting || Preview.noRoom => [ticket('WAITING')],
    Preview.called => [ticket('CALLED')],
    Preview.consultation => [ticket('IN_SERVICE')],
    Preview.labWaiting || Preview.labCalled => [
      ticket('COMPLETED'),
      ticket(
        scenario == Preview.labCalled ? 'CALLED' : 'WAITING',
        'LAB',
        'P.105',
        7,
      ),
    ],
    Preview.imaging => [
      ticket('COMPLETED'),
      ticket('IN_SERVICE', 'IMAGING', 'P.103', 4),
    ],
    Preview.pharmacy => [
      ticket('COMPLETED'),
      ticket('WAITING', 'PHARMACY', 'P.101', 8),
    ],
    Preview.skipped => [ticket('SKIPPED')],
    Preview.voided => [ticket('CANCELLED')],
    Preview.ticketUnknown => [ticket('UNSPECIFIED')],
    _ => [ticket('COMPLETED')],
  };

  BookingPreview() {
    BookingApiFixture(fake);
    final api = fake.overrides;
    api['/api/catalog/services'] = (_) => reply({
      'data': [
        bookingServiceBody(),
        {
          ...bookingServiceBody(id: 'exam'),
          'name': 'Siêu âm thai 2D',
          'summary': 'Khảo sát sự phát triển của thai nhi.',
        },
        {
          ...bookingServiceBody(id: 'care'),
          'name': 'Khám và tư vấn trước sinh',
          'summary': 'Trao đổi cùng bác sĩ về kế hoạch sinh.',
        },
        {
          ...bookingServiceBody(id: 'check'),
          'name': 'Khám phụ khoa tổng quát',
          'summary': 'Thăm khám và tư vấn sức khỏe phụ khoa.',
        },
      ],
      'meta': {'page': 1, 'limit': 100, 'total': 4},
    });
    api['/api/doctors/$bookingDoctorId'] = (_) => reply({
      ...bookingDoctorBody(),
      'displayName': 'ThS. BS. Nguyễn Minh An',
    });
    api['/api/appointment/bookable-slots'] = (request) {
      final date = (request.queryParameters['from'] as String).substring(0, 10);
      final mode = request.queryParameters['selectionMode'] as String;
      return reply({
        'items': [
          if (date != dateOnly(clinicTime(time(0, 0, 2))))
            for (final h in ['08', '09', '10', '13', '14', '15', '16', '17'])
              {
                ...bookingSlotBody(
                  date: date,
                  mode: mode,
                  available: h != '10' && h != '14',
                ),
                'startAt': '${date}T$h:00:00+07:00',
                'endAt': '${date}T$h:30:00+07:00',
              },
        ],
      });
    };
    final reserve = api['/api/appointment/slot-holds']!;
    api['/api/appointment/slot-holds'] = (request) {
      if (scenario == Preview.slotTaken) {
        return reply({
          'error': {'code': 'SLOT_NOT_AVAILABLE', 'message': 'Unavailable'},
        }, 409);
      }
      hold = Map<String, dynamic>.from(request.data as Map);
      return reserve(request);
    };
    api['/api/appointment/appointments'] = (request) {
      if (request.method == 'POST') {
        if (scenario == Preview.confirmFailed) {
          return reply({'message': 'Unavailable'}, 503);
        }
        created = true;
        return reply(appointment, 201);
      }
      if (scenario == Preview.appointmentFailure) {
        return reply({'message': 'Unavailable'}, 503);
      }
      final filter = request.queryParameters['status'];
      return reply({
        'items': [
          if ((scenario != Preview.booking || created) &&
              scenario != Preview.empty &&
              (filter == null || filter == status))
            appointment,
        ],
        'nextPageToken': null,
      });
    };
    api['/api/appointment/appointments/$bookedAppointmentId'] = (_) =>
        reply(appointment);
    api['/api/queue/me/journeys/active'] = (_) {
      if (scenario == Preview.queueFailure) {
        return reply({'message': 'Unavailable'}, 503);
      }
      if (!['CHECKED_IN', 'IN_CLINICAL_CARE'].contains(status) ||
          scenario == Preview.inactive) {
        return reply({'message': 'ACTIVE_JOURNEY_NOT_FOUND'}, 404);
      }
      return reply({
        'data': {
          'id': 'journey',
          'appointmentId': bookedAppointmentId,
          'version': version,
          'state': 'JOURNEY_STATE_ACTIVE',
          'tickets': tickets,
        },
      });
    };
    api['/api/billing/invoices'] = (_) => reply({
      'items': [
        if (['CHECKED_IN', 'IN_CLINICAL_CARE', 'COMPLETED'].contains(status))
          {
            ...invoiceBody(status: 'PAID', balance: 0),
            'paidMinor': 400000,
            'totalMinor': 400000,
            'lines': [
              {
                'descriptionSnapshot': 'Khám thai định kỳ',
                'quantity': 1,
                'unitAmountMinor': 250000,
                'lineAmountMinor': 250000,
              },
              {
                'descriptionSnapshot': 'Phụ phí chọn bác sĩ',
                'quantity': 1,
                'unitAmountMinor': 150000,
                'lineAmountMinor': 150000,
              },
            ],
            'appointmentId': bookedAppointmentId,
            'createdAt': time(8, 40).toIso8601String(),
            'paidAt': time(8, 41).toIso8601String(),
          },
      ],
      'nextPageToken': null,
    });
    for (final path in [
      HealthRepository.schedules,
      '/api/treatment-plans',
      '/api/prescriptions',
    ]) {
      api[path] = (_) => reply({'data': []});
    }
    api['/api/medical-records/encounters/record'] = (_) => reply({
      'data': {
        'id': 'record',
        'patientId': patientBody()['id'],
        'appointmentId': bookedAppointmentId,
        'orders': [
          {
            'catalogServiceId': 'exam',
            'structuredResult': {'fileId': 'doc'},
          },
        ],
      },
    });
    api['/api/catalog/services/exam'] = (_) =>
        reply({'name': 'Siêu âm thai 2D'});
    api['/api/documents/encounter-reports/record'] = (_) => reply({
      'data': {'documentId': 'summary'},
    });
    api['/api/documents/clinical-results/record'] = (_) => reply({
      'data': [
        {'id': 'doc', 'fileName': 'report.pdf'},
      ],
    });
  }
}
