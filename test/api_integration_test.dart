import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/api/repositories.dart';
import 'package:maternal_health_care/app_data.dart';

import 'support/fake_api.dart';

void main() {
  test(
    'Concurrent 401 requests share one refresh and persist the rotated pair',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      final started = Completer<void>();
      final release = Completer<void>();
      var refreshes = 0;
      fake.overrides['/auth/refresh'] = (_) async {
        refreshes++;
        started.complete();
        await release.future;
        return reply(sessionBody(access: 'access-new', refresh: 'refresh-new'));
      };
      for (final path in ['/one', '/two']) {
        fake.overrides[path] = (options) =>
            options.headers['Authorization'] == 'Bearer access-new'
            ? reply({'ok': true})
            : reply({'message': 'Unauthorized'}, 401);
      }
      final results = Future.wait([
        fake.api.request('GET', '/one'),
        fake.api.request('GET', '/two'),
      ]);
      await started.future;
      await Future<void>.delayed(Duration.zero);
      release.complete();
      expect(await results, [
        {'ok': true},
        {'ok': true},
      ]);
      expect(refreshes, 1);
      expect(jsonDecode(fake.storage.value!)['refreshToken'], 'refresh-new');
      await fake.api.logout();
      expect(fake.storage.value, isNull);
      expect(fake.adapter.requests.last.data, {'refreshToken': 'refresh-new'});
    },
  );

  test('A second 401 expires the session after a single retry', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    var expired = 0;
    fake.api.onSessionExpired = () => expired++;
    fake.overrides['/protected'] = (_) =>
        reply({'message': 'Unauthorized'}, 401);
    await expectLater(
      fake.api.request('GET', '/protected'),
      throwsA(isA<ApiException>()),
    );
    expect(
      fake.adapter.requests.where((r) => r.path == '/protected').length,
      2,
    );
    expect(
      fake.adapter.requests.where((r) => r.path == '/auth/refresh').length,
      1,
    );
    expect(expired, 1);
    expect(fake.api.session, isNull);
    expect(fake.storage.value, isNull);
  });

  test('Refresh rejection clears persisted credentials', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    fake.overrides['/protected'] = (_) =>
        reply({'message': 'Unauthorized'}, 401);
    fake.overrides['/auth/refresh'] = (_) =>
        reply({'message': 'Unauthorized'}, 401);
    await expectLater(
      fake.api.request('GET', '/protected'),
      throwsA(isA<ApiException>()),
    );
    expect(fake.storage.value, isNull);
  });

  test('403 and incorrect login credentials never trigger refresh', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    fake.overrides['/forbidden'] = (_) => reply({
      'error': {'code': 'FORBIDDEN'},
    }, 403);
    fake.overrides['/auth/login'] = (_) =>
        reply({'message': 'Invalid credentials'}, 401);
    await expectLater(
      fake.api.request('GET', '/forbidden'),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      AuthRepository(fake.api).login('patient@example.com', 'wrongpassword'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Email hoặc mật khẩu không đúng.',
        ),
      ),
    );
    expect(
      fake.adapter.requests.any((r) => r.path == '/auth/refresh'),
      isFalse,
    );
  });

  test(
    'A temporary refresh outage keeps the session available for retry',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      fake.overrides['/protected'] = (_) =>
          reply({'message': 'Unauthorized'}, 401);
      fake.overrides['/auth/refresh'] = (_) =>
          reply({'message': 'Unavailable'}, 503);
      await expectLater(
        fake.api.request('GET', '/protected'),
        throwsA(isA<ApiException>()),
      );
      expect(fake.api.session, isNotNull);
      expect(fake.storage.value, isNotNull);
    },
  );

  test('Profile writes preserve national ID and send only the PUT DTO with version', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    final repo = PatientRepository(fake.api);
    final patient = await repo.me();
    await repo.save(
      name: 'Tên Mới',
      phone: patient.phone,
      birthday: patient.dateOfBirth,
      address: patient.address,
      nationalId: patient.nationalId,
      version: patient.version,
    );
    expect(fake.adapter.requests.last.data, {
      'fullName': 'Tên Mới',
      'phoneNumber': '+84901234567',
      'dateOfBirth': '1997-06-15',
      'address': 'TP. Hồ Chí Minh',
      'nationalId': '012345678901',
      'version': 1,
    });
    expect(patient.id, isNot(fake.api.session!.user.id));
  });

  test(
    'Only the known queue 404 is empty; unknown route 404 remains an error',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      final queue = QueueRepository(fake.api);
      expect(await queue.active(), isNull);
      fake.overrides['/api/queue/me/journeys/active'] = (_) =>
          reply({'message': 'No route'}, 404);
      await expectLater(queue.active(), throwsA(isA<ApiException>()));
    },
  );

  test(
    'Queue parses protobuf times, string versions and missing timestamps',
    () {
      final journey = QueueJourney.fromJson({
        'id': 'journey',
        'appointmentId': null,
        'state': 'JOURNEY_STATE_ACTIVE',
        'version': '2',
        'tickets': [
          {
            'id': 'ticket',
            'ticketCode': '101-03',
            'state': 'TICKET_STATE_CALLED',
            'version': '3',
            'enqueuedAt': {'seconds': '1794099600', 'nanos': 123000000},
          },
        ],
      });
      expect(journey.version, '2');
      expect(journey.tickets.single.version, '3');
      expect(
        journey.tickets.single.enqueuedAt!.toUtc().millisecondsSinceEpoch,
        1794099600123,
      );
      expect(journey.tickets.single.calledAt, isNull);
      expect(journey.tickets.single.stateLabel, 'Đến lượt của bạn');
    },
  );

  test(
    'Appointment pages keep filter and use cursor rather than page number',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [appointmentBody(status: 'SOME_NEW_STATUS')],
        'nextPageToken': 'next-token',
      });
      final page = await AppointmentRepository(fake.api)
          .list(status: 'BOOKED', cursor: 'previous-token');
      expect(fake.adapter.requests.last.queryParameters, {
        'limit': 20,
        'status': 'BOOKED',
        'cursor': 'previous-token',
      });
      expect(page.nextCursor, 'next-token');
      expect(page.items.single.status, AppointmentStatus.unknown);
      expect(page.items.single.estimatedTotal, 250000);
      expect(page.items.single.startAt.toUtc(), DateTime.utc(2026, 11, 8, 1));
    },
  );

  test(
    'Account without a patient profile goes to onboarding, not login',
    () async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/patients/me'] = (_) => reply({
        'error': {'code': 'PATIENT_PROFILE_NOT_FOUND'},
      }, 404);
      final store = AppStore(api: fake.api);
      addTearDown(store.dispose);
      await store.initialize();
      expect(store.phase, SessionPhase.needsProfile);
      expect(store.user, isNotNull);
      expect(store.patient, isNull);
    },
  );

  test(
    'Late appointment responses cannot restore private data after logout',
    () async {
      final fake = FakeApi(persisted: true);
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      fake.overrides['/api/appointment/appointments'] = (options) {
        if (options.queryParameters['from'] != null) {
          return reply({'items': [], 'nextPageToken': null});
        }
        started.complete();
        return response.future;
      };
      final store = AppStore(api: fake.api);
      addTearDown(store.dispose);
      await store.initialize();
      await started.future;
      await store.logout();
      response.complete(
        reply({
          'items': [appointmentBody()],
          'nextPageToken': null,
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(store.phase, SessionPhase.signedOut);
      expect(store.patient, isNull);
      expect(store.appointments, isEmpty);
      expect(store.queue, isNull);
    },
  );
}
