import 'package:dio/dio.dart';

import 'fake_api.dart';

const bookingServiceId = '33333333-3333-4333-8333-333333333333';
const bookingSpecialtyId = '44444444-4444-4444-8444-444444444444';
const bookingDoctorId = '55555555-5555-4555-8555-555555555555';
const bookingHoldId = '88888888-8888-4888-8888-888888888888';
const bookedAppointmentId = '99999999-9999-4999-8999-999999999999';
Map<String, dynamic> bookingServiceBody({
  String id = bookingServiceId,
  String status = 'ACTIVE',
  bool enabled = true,
  String? notice,
}) => {
  'id': id,
  'name': 'Khám thai định kỳ',
  'specialtyId': bookingSpecialtyId,
  'summary': 'Theo dõi sức khỏe mẹ và bé',
  'durationMinutes': 30,
  'status': status,
  'bookingEnabled': enabled,
  'content': {
    'notice': {'type': notice},
  },
  'prices': [
    {'amountMinor': 250000, 'currency': 'VND', 'status': 'ACTIVE'},
  ],
};
Map<String, dynamic> bookingDoctorBody() => {
  'id': bookingDoctorId,
  'status': 'ACTIVE',
  'consultationRank': 'MASTER',
  'profile': {'fullName': 'Nguyễn Minh An', 'professionalTitle': 'ThS. BS'},
  'specialties': [
    {'id': bookingSpecialtyId, 'name': 'Sản khoa'},
  ],
};
Map<String, dynamic> bookingSlotBody({
  String date = '2026-11-30',
  String mode = 'RANK',
  bool available = true,
}) => {
  'serviceId': bookingServiceId,
  'selectionMode': mode,
  if (mode == 'DOCTOR') 'doctorId': bookingDoctorId,
  if (mode == 'RANK') 'rankCode': 'BASIC',
  'startAt': '${date}T09:00:00+07:00',
  'endAt': '${date}T09:30:00+07:00',
  'availableCapacity': available ? 1 : 0,
  'isAvailable': available,
};

class BookingApiFixture {
  BookingApiFixture(this.fake, {DateTime Function()? now})
    : now = now ?? DateTime.now {
    fake.overrides['/api/catalog/services'] = (_) => reply({
      'data': [bookingServiceBody()],
      'meta': {'page': 1, 'limit': 100, 'total': 1},
    });
    fake.overrides['/api/doctors/specialties'] = (_) => reply({
      'data': [
        {'id': bookingSpecialtyId, 'name': 'Sản khoa', 'status': 'ACTIVE'},
      ],
    });
    fake.overrides['/api/doctors'] = (_) => reply({
      'data': [bookingDoctorBody()],
      'meta': {'nextCursor': null},
    });
    fake.overrides['/api/doctors/$bookingDoctorId'] = (_) =>
        reply({'data': bookingDoctorBody()});
    fake.overrides['/api/catalog/services/$bookingServiceId/estimate'] =
        (request) {
          final surcharge =
              request.queryParameters['doctorRankCode'] == 'MASTER'
              ? 123000
              : 0;
          return reply({
            'data': {
              'basePrice': {'amountMinor': 250000, 'currency': 'VND'},
              'doctorRankSurcharge': surcharge == 0
                  ? null
                  : {'amountMinor': surcharge},
              'estimatedTotal': {
                'amountMinor': 250000 + surcharge,
                'currency': 'VND',
              },
            },
          });
        };
    fake.overrides['/api/appointment/bookable-slots'] = (request) => reply({
      'items': [
        bookingSlotBody(
          date: (request.queryParameters['from'] as String).substring(0, 10),
          mode: request.queryParameters['selectionMode'] as String,
          available: available,
        ),
      ],
    });
    fake.overrides['/api/appointment/slot-holds'] = (_) => reply({
      'id': bookingHoldId,
      'expiresAt': this
          .now()
          .add(const Duration(minutes: 5))
          .toUtc()
          .toIso8601String(),
    }, 201);
    fake.overrides['/api/appointment/slot-holds/$bookingHoldId'] = (_) =>
        reply(null, 204);
    fake.overrides['/api/appointment/appointments'] = (request) {
      if (request.method == 'GET') {
        return reply({
          'items': created ? [appointment] : [],
          'nextPageToken': null,
        });
      }
      created = true;
      return reply(appointment, 201);
    };
    fake.overrides['/api/appointment/appointments/$bookedAppointmentId'] = (
      _,
    ) => reply(appointment);
  }
  final FakeApi fake;
  final DateTime Function() now;
  bool created = false;
  bool available = true;
  Map<String, dynamic> get appointment => {
    ...appointmentBody(id: bookedAppointmentId),
    'appointmentCode': 'APTM-BOOKING-TEST',
    'assignedDoctorId': bookingDoctorId,
    'startAt': bookingSlotBody()['startAt'],
    'endAt': bookingSlotBody()['endAt'],
    'pricing': {
      'serviceName': 'Khám thai định kỳ',
      'estimatedTotalMinor': 250000,
      'currency': 'VND',
    },
  };
  Iterable<RequestOptions> get mutations => fake.adapter.requests.where(
    (request) => ['POST', 'DELETE'].contains(request.method),
  );
}
