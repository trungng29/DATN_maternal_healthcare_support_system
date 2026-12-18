import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/auth/views/password_screen.dart';
import 'package:maternal_health_care/features/billing/models/invoice.dart';
import 'package:maternal_health_care/features/billing/repositories/billing_repository.dart';
import 'package:maternal_health_care/features/billing/viewmodels/billing_view_model.dart';
import 'package:maternal_health_care/features/chat/repositories/chat_repository.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';
import 'package:maternal_health_care/features/profile/repositories/patient_repository.dart';
import 'package:maternal_health_care/features/queue/views/queue_screen.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';

Future<FakeApi> signedIn() async {
  final fake = FakeApi();
  await fake.api.acceptSession(Session.fromJson(sessionBody()));
  addTearDown(fake.api.close);
  return fake;
}

void main() {
  test(
    'Patient contacts use priority and upload retries retain a multipart body',
    () async {
      final fake = await signedIn();
      final repo = PatientRepository(fake.api);
      final data = patientBody()
        ..['emergencyContacts'] = [
          for (final i in [2, 1])
            {
              'id': 'c$i',
              'priority': i,
              'fullName': 'Contact $i',
              'phoneNumber': '0901111111',
              'relationship': 'Mẹ',
            },
        ];
      fake.overrides['/api/patients/me'] = (_) => reply({'data': data});
      final p = await repo.me();
      expect(p.contacts.first.id, 'c1');
      expect(displayPhone(p.phone), '0901 234 567');
      expect(p.phone, '+84901234567');
      final root = '/api/patients/${p.id}/emergency-contacts';
      for (final path in [root, '$root/c2', '$root/order']) {
        fake.overrides[path] = (_) => reply(null, 204);
      }
      await repo.saveContact(
        p.id,
        name: ' A ',
        phone: '0901 111 111',
        relationship: ' Mẹ ',
      );
      expect(fake.adapter.requests.last.data, {
        'fullName': 'A',
        'phoneNumber': '0901111111',
        'relationship': 'Mẹ',
      });
      await repo.saveContact(
        p.id,
        id: 'c2',
        name: 'B',
        phone: '0901111111',
        relationship: 'Bố',
      );
      expect(fake.adapter.requests.last.method, 'PATCH');
      await repo.reorder(p.id, ['c2', 'c1']);
      expect(fake.adapter.requests.last.data['contactIds'], ['c2', 'c1']);
      await repo.removeContact(p.id, 'c2');
      expect(fake.adapter.requests.last.method, 'DELETE');
      var sent = 0;
      fake.overrides['/api/patients/me/avatar'] = (r) {
        expect((r.data as FormData).files.single.key, 'file');
        expect(r.contentType, startsWith('multipart/form-data'));
        return ++sent == 1 ? reply({}, 401) : reply(null, 204);
      };
      await repo.updateAvatar(
        Uint8List.fromList([255, 216, ...List.filled(16, 0)]),
      );
      expect(sent, 2);
    },
  );
  test('Reset links are parsed locally and unrelated links are rejected', () {
    expect(
      resetToken('https://sample.test/dat-lai-mat-khau?token=abc%2B123'),
      'abc+123',
    );
    expect(resetToken('https://sample.test/reset-password?wrong=1'), isNull);
    expect(resetToken('https://sample.test/profile?token=foo'), isNull);
    expect(resetToken('single-token'), 'single-token');
  });
  test('Two invoice types for one visit remain distinct and unrelated visits are excluded', () async {
    final fake = await signedIn();
    final line = (invoiceBody()['lines'] as List).first as Map<String, dynamic>;
    final appointment = invoiceBody(id: 'a')
      ..['appointmentId'] = 'visit'
      ..['lines'] = [
        line,
        {...line, 'descriptionSnapshot': 'Doctor rank surcharge MASTER'},
      ];
    final lab = invoiceBody(id: 'b')
      ..['appointmentId'] = 'visit'
      ..['lines'] = [
        for (final label in ['Siêu âm', 'Sàng lọc'])
          {
            ...line,
            'descriptionSnapshot': label,
            'source': 'PERFORMED_SERVICE',
          },
      ];
    fake.overrides['/api/billing/invoices'] = (r) {
      expect(r.queryParameters['appointmentId'], 'visit');
      return reply({
        'items': [appointment, lab, invoiceBody(id: 'other')],
      });
    };
    final vm = BillingViewModel(
      BillingRepository(fake.api),
      appointmentId: 'visit',
    );
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.items.map((i) => i.description), [
      'Khám thai',
      'Cận lâm sàng · 2 dịch vụ',
    ]);
    expect(
      vm.items.first.lines.last.displayName,
      'Phụ phí bác sĩ theo yêu cầu',
    );
    expect(
      Invoice.fromJson(invoiceBody(status: 'PAID', balance: 0))
          .canPreviewPayment,
      isFalse,
    );
  });
  test(
    'Summary paginates once and a live event refreshes a cached balance',
    () async {
      final fake = await signedIn();
      var count = 0;
      fake.overrides['/api/billing/invoices'] = (r) {
        count++;
        final second = r.queryParameters['cursor'] == 'page2';
        return reply({
          'items': [invoiceBody(id: second ? 'b' : 'a')],
          'nextPageToken': second ? null : 'page2',
        });
      };
      final billing = BillingViewModel(BillingRepository(fake.api));
      addTearDown(billing.dispose);
      await billing.loadSummary();
      expect(billing.outstandingTotal, 500000);
      await billing.loadSummary(background: true);
      expect(count, 2);
      billing.invalidateSummary();
      await billing.loadSummary(background: true);
      expect(count, 4);
    },
  );
  test('Clinical data is isolated by appointment, patient and issued prescription items', () async {
    final fake = await signedIn();
    final repo = HealthRepository(fake.api);
    final a = Appointment.fromJson(appointmentBody(status: 'COMPLETED'));
    fake.overrides['/api/medical-records/encounters'] = (r) => reply({
      'total': 2,
      'data': r.queryParameters['page'] == 1
          ? [
              {'id': 'wrong', 'appointmentId': 'other'},
            ]
          : [
              {'id': 'visit', 'appointmentId': a.id},
            ],
    });
    fake.overrides['/api/medical-records/encounters/visit'] = (_) => reply({
      'data': {
        'id': 'visit',
        'appointmentId': a.id,
        'clinicalSummary': 'Tóm tắt',
      },
    });
    fake.overrides['/api/documents/encounter-reports/visit'] = (_) => reply({
      'data': {'documentId': 'abc', 'viewUrl': 'https://example.org/ignored'},
    });
    fake.overrides['/api/documents/clinical-results/visit'] = (_) =>
        reply({}, 403);
    final rx = {
      'encounterId': 'visit',
      'status': 'ISSUED',
      'patientId': 'mine',
      'items': [
        {'id': 'item'},
      ],
    };
    fake.overrides['/api/prescriptions'] = (_) => reply({
      'data': [
        rx,
        {...rx, 'status': 'DRAFT'},
        {...rx, 'patientId': 'other'},
        {...rx, 'encounterId': 'other'},
      ],
    });
    fake.overrides[HealthRepository.schedules] = (_) => reply({
      'data': [
        {'prescriptionItemId': 'item'},
        {'prescriptionItemId': 'private'},
      ],
    });
    final value = (await repo.visit(a, 'mine'))!;
    expect(value.files.single.path, '/api/documents/abc/content');
    expect(value.prescriptions, hasLength(1));
    expect(value.schedules.keys, ['item']);
    expect(value.errors.values.single, contains('quyền'));
    expect(value.encounter?['clinicalSummary'], 'Tóm tắt');
    const path = '${HealthRepository.schedules}/item';
    fake.overrides[path] = (_) => reply(null, 204);
    await repo.schedule(
      'item',
      start: DateTime(2026, 12, 17),
      times: ['08:15'],
      version: 2,
    );
    expect(fake.adapter.requests.last.data, {
      'startDate': '2026-12-17',
      'times': ['08:15'],
      'expectedVersion': 2,
    });
    await repo.removeSchedule('item', 3);
    expect(fake.adapter.requests.last.headers['If-Match'], '3');
  });
  test(
    'Guest chat reuses only its guest token and deletes the same conversation',
    () async {
      final adapter = FakeAdapter(
        (r) => r.method == 'DELETE'
            ? reply(null, 204)
            : reply({
                'answer': 'Thông báo',
                'response_type': 'safety_alert',
                'conversation_id': 'session',
                'guest_session_token': 'guest-123',
              }),
      );
      final client = Dio(BaseOptions(baseUrl: 'https://chat.test'))
        ..httpClientAdapter = adapter;
      final chat = ChatRepository(client: client);
      final first = await chat.send('Câu hỏi thử nghiệm');
      expect(first.type, 'safety_alert');
      await chat.send('Lượt hai');
      await chat.close();
      expect(
        adapter.requests.first.data.keys,
        unorderedEquals(['message', 'client_request_id']),
      );
      expect(adapter.requests[1].data['conversation_id'], 'session');
      expect(adapter.requests[1].headers['X-Guest-Session-Token'], 'guest-123');
      expect(adapter.requests.last.path, '/api/chat/sessions/session');
      expect(adapter.requests.last.method, 'DELETE');
      expect(
        adapter.requests.every((r) => !r.headers.containsKey('Authorization')),
        isTrue,
      );
    },
  );
  testWidgets(
    'A called ticket takes priority and a stale notification cannot show the wrong visit',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/queue/me/journeys/active'] = (_) => reply({
        'data': {
          'id': 'live',
          'state': 'JOURNEY_STATE_ACTIVE',
          'version': 1,
          'tickets': [
            for (final status in ['WAITING', 'CALLED'])
              {
                'id': status,
                'state': 'TICKET_STATE_$status',
                'ticketCode': status == 'WAITING' ? 'A01' : 'A02',
                'roomCode': 'P2',
                'stageCode': 'CONSULTATION',
                'version': 1,
              },
          ],
        },
      });
      final store = AppStore(api: fake.api);
      await tester.pumpWidget(MaternalHealthCareApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('A02 · P2'), findsOneWidget);
      expect(find.text('Đến lượt của bạn'), findsOneWidget);
      await tester.tap(find.text('Theo dõi lượt khám'));
      await tester.pumpAndSettle();
      expect(find.text('Tiến độ lượt khám'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      final ctx = tester.element(find.byType(NavigationBar));
      Navigator.push<void>(
        ctx,
        MaterialPageRoute(
          builder: (_) => QueueScreen(store: store, resourceId: 'expired'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lượt khám không còn hoạt động'), findsOneWidget);
      expect(find.text('A02'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  test('Daily reminders ignore cancelled drugs, foreign prescriptions and expired dates', () async {
    final fake = await signedIn();
    final repo = HealthRepository(fake.api);
    fake.overrides[HealthRepository.schedules] = (_) => reply({
      'data': [
        for (final id in ['today', 'expired', 'cancelled', 'foreign'])
          {
            'prescriptionItemId': id,
            'startDate': '2026-12-15',
            'endDate': id == 'expired' ? '2026-12-16' : '2026-12-17',
            'times': ['20:00', '08:00'],
          },
      ],
    });
    fake.overrides['/api/prescriptions'] = (_) => reply({
      'data': [
        for (final id in ['today', 'expired', 'cancelled', 'foreign'])
          {
            'patientId': id == 'foreign' ? 'other' : 'mine',
            'status': id == 'cancelled' ? 'CANCELLED' : 'ISSUED',
            'items': [
              {'id': id, 'medicationName': id},
            ],
          },
      ],
    });
    final doses = await repo.dosesForDay('mine', '2026-12-17');
    expect(doses.map((d) => d.name), ['today', 'today']);
    expect(doses.map((d) => d.time), ['08:00', '20:00']);
    expect(await repo.dosesForDay('mine', '2026-12-18'), isEmpty);
  });
  testWidgets(
    'Android Back protects unsaved changes and returns to the profile tab',
    (tester) async {
      final fake = FakeApi(persisted: true);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chỉnh sửa'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Họ tên đang sửa',
      );
      await tester.pumpAndSettle();
      for (final action in ['Tiếp tục sửa', 'Bỏ thay đổi']) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Bỏ thay đổi?'), findsOneWidget);
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        if (action == 'Tiếp tục sửa') {
          expect(find.text('Họ tên đang sửa'), findsOneWidget);
        }
      }
      expect(find.text('Thông tin cá nhân'), findsOneWidget);
      expect(fake.adapter.requests.where((r) => r.method == 'PUT'), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final (width, scale) in [(320.0, 1.6), (360.0, 1.3), (412.0, 1.0)]) {
    testWidgets(
      'Three patient tabs and long profile at $width dp / $scale text scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 760);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final fake = FakeApi(persisted: true);
        fake.overrides['/api/patients/me'] = (_) => reply({
          'data': patientBody(name: 'Nguyễn Thị Phương Anh Minh Châu')
            ..['address'] = 'Tầng 12, khu dân cư Phương Mai, phường Phương Mai, thành phố Hà Nội',
        });
        await tester.pumpWidget(
          MaternalHealthCareApp(store: AppStore(api: fake.api)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(NavigationDestination), findsNWidgets(3));
        expect(
          fake.adapter.requests.where((r) => r.path == '/api/billing/invoices'),
          isEmpty,
        );
        await tester.tap(find.text('Cá nhân'));
        await tester.pumpAndSettle();
        expect(find.text('Hoàn thiện hồ sơ'), findsNothing);
        expect(find.text('Chỉnh sửa'), findsOneWidget);
        await tester.ensureVisible(find.text('Chỉnh sửa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chỉnh sửa'));
        await tester.pumpAndSettle();
        expect(find.text('Chỉnh sửa hồ sơ'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Thông tin cá nhân'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
