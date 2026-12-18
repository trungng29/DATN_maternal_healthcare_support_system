import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/appointments/views/appointment_detail_screen.dart';
import 'package:maternal_health_care/features/billing/repositories/billing_repository.dart';
import 'package:maternal_health_care/features/billing/views/visit_invoices.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';
import 'support/home_scenarios.dart';

const details = '/api/appointment/appointments/current';
const records = '/api/medical-records/encounters/record';
const invoices = '/api/billing/invoices';
final owner = patientBody()['id'] as String;

Map<String, dynamic> bill(String id) =>
    invoiceBody(id: id, status: 'PAID', balance: 0)
      ..['appointmentId'] = 'current'
      ..['invoiceNumber'] = 'INV-$id'
      ..['type'] = 'BASE'
      ..['payment'] = {'method': 'MANUAL_BANK_TRANSFER'};

FakeApi clinicalVisit() {
  final fake = FakeApi(persisted: true);
  fake.overrides[details] = (_) => reply({
    ...appointmentBody(id: 'current', status: 'COMPLETED'),
    'patientId': owner,
    'encounterId': 'record',
    'channel': 'ONLINE',
    'selectionMode': 'DOCTOR',
    'assignedDoctorId': 'doctor',
    'specialtyName': 'Sản khoa',
    'reasonForVisit': 'Khám theo hẹn',
    'createdAt': '2026-11-07T09:00:00Z',
    'checkedInAt': '2026-11-08T00:40:00Z',
    'clinicalStartedAt': '2026-11-08T01:01:00Z',
    'completedAt': '2026-11-08T01:23:00Z',
  });
  fake.overrides['/api/doctors/doctor'] = (_) =>
      reply({'displayName': 'BS. Minh'});
  fake.overrides[records] = (_) => reply({
    'data': {
      'id': 'record',
      'appointmentId': 'current',
      'patientId': owner,
      'chiefComplaint': 'KHÁM THEO HẸN',
      'clinicalSummary': 'Kết luận mẫu',
      'diagnoses': [
        {'description': 'Chẩn đoán mẫu'},
      ],
      'notes': [
        {'content': 'Lời dặn mẫu'},
      ],
      'vitalSigns': [
        {'systolic': 110, 'diastolic': 70, 'height': '150', 'weight': '50'},
      ],
      'orders': [
        {
          'catalogServiceId': 'exam',
          'structuredResult': {'fileId': 'doc'},
        },
      ],
    },
  });
  fake.overrides['/api/catalog/services/exam'] = (_) =>
      reply({'name': 'Siêu âm thai 2D'});
  fake.overrides['/api/documents/encounter-reports/record'] = (_) => reply({
    'data': {'documentId': 'summary'},
  });
  fake.overrides['/api/documents/clinical-results/record'] = (_) => reply({
    'data': [
      {'id': 'doc', 'fileName': 'report.pdf'},
      {'id': 'doc2', 'fileName': 'other.pdf', 'patientId': 'other'},
    ],
  });
  fake.overrides['/api/treatment-plans'] = (_) => reply({
    'data': [
      {
        'sourceEncounterId': 'record',
        'patientId': owner,
        'status': 'ACTIVE',
        'title': 'Theo dõi sau khám',
      },
      {
        'sourceEncounterId': 'other',
        'patientId': owner,
        'status': 'ACTIVE',
        'title': 'Sai hồ sơ',
      },
    ],
  });
  fake.overrides['/api/prescriptions'] = (_) => reply({
    'data': [
      {
        'encounterId': 'record',
        'patientId': owner,
        'status': 'ISSUED',
        'supersedesPrescriptionId': 'old-rx',
        'issuedAt': '2026-11-08T01:20:00Z',
        'items': [
          {
            'id': 'drug',
            'medicationName': 'Thuốc mẫu 10 mg',
            'strength': '10mg',
            'instruction': 'Hướng dẫn mẫu',
          },
        ],
      },
      {
        'id': 'old-rx',
        'patientId': owner,
        'status': 'ISSUED',
        'encounterId': 'record',
        'items': [
          {
            'id': 'previous',
            'medicationName': 'Thuốc trong đơn cũ',
            'instruction': 'Liều thuốc cũ',
          },
        ],
      },
      {
        'encounterId': 'other',
        'patientId': owner,
        'status': 'ISSUED',
        'items': [
          {'id': 'unrelated', 'medicationName': 'Thuốc khác'},
        ],
      },
    ],
  });
  fake.overrides[HealthRepository.schedules] = (_) => reply({'data': []});
  fake.overrides[invoices] = (r) {
    final second = r.queryParameters['cursor'] == 'page2';
    return reply({
      'items': [
        bill('first'),
        if (second)
          {
            ...bill('second'),
            'type': 'SUPPLEMENTAL',
            'payment': {'method': 'VNPAY'},
            'lines': [
              {
                ...(invoiceBody()['lines'] as List).first as Map,
                'source': 'PERFORMED_SERVICE',
                'descriptionSnapshot': 'Dịch vụ bổ sung',
              },
            ],
          },
        {...bill('foreign'), 'patientId': 'other'},
        {...bill('wrong'), 'appointmentId': 'other'},
        {...bill('stale'), 'encounterId': 'old'},
      ],
      'nextPageToken': second ? null : 'page2',
    });
  };
  return fake;
}

Future<AppStore> open(
  WidgetTester tester,
  FakeApi fake, {
  bool notification = false,
}) async {
  final store = AppStore(api: fake.api, enablePush: false);
  await tester.pumpWidget(MaternalHealthCareApp(store: store));
  await tester.pumpAndSettle();
  expect(fake.adapter.requests.where((r) => r.path == invoices), isEmpty);
  if (notification) {
    await tester.tap(find.byTooltip('Mở thông báo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thông báo thanh toán'));
  } else {
    Navigator.of(tester.element(find.byType(NavigationBar))).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            AppointmentDetailScreen(store: store, appointmentId: 'current'),
      ),
    );
  }
  await tester.pumpAndSettle();
  return store;
}

Future<void> show(WidgetTester tester, String label) async {
  final list = find
      .descendant(
        of: find.byType(AppointmentDetailScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(
    find.text(label),
    265,
    scrollable: list,
    maxScrolls: 45,
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  for (final width in [320.0, 411.0]) {
    testWidgets(
      'One visit includes all sections and only its own records at ${width}dp',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 730);
        tester.platformDispatcher.textScaleFactorTestValue = width == 320
            ? 1.6
            : 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final fake = clinicalVisit();
        await open(tester, fake);
        expect(find.text('08:00 – 08:30'), findsOneWidget);
        expect(find.text('Chi phí lần khám'), findsNothing);
        expect(find.text('Nguyễn Thị An'), findsOneWidget);
        for (final field in ['Sinh ngày', 'SĐT', 'CCCD', '012345678901']) {
          expect(find.textContaining(field), findsNothing);
        }
        await show(tester, 'Khám theo hẹn');
        expect(find.text('Sản khoa'), findsOneWidget);
        await show(tester, 'Kết quả khám bệnh');
        for (final field in [
          'Chẩn đoán mẫu',
          'Kết luận mẫu',
          'Lời dặn mẫu',
          'KHÁM THEO HẸN',
          'Chỉ số khi khám',
          '110/70',
          '22.2',
          'Chỉ định và tài liệu',
          'Mở phiếu tổng hợp',
          'Xem kết quả PDF',
          'Ngày kê đơn',
        ]) {
          expect(find.textContaining(field), findsNothing, reason: field);
        }
        for (final label in [
          'Phiếu kết quả khám bệnh',
          'Siêu âm thai 2D',
          'Theo dõi sau khám',
          'Thuốc mẫu 10 mg',
          'Đặt lịch dùng thuốc',
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        for (final label in ['Sai hồ sơ', 'other.pdf', 'Thuốc khác']) {
          expect(find.text(label), findsNothing);
        }
        expect(find.text('Đơn đã được thay thế'), findsOneWidget);
        expect(find.text('Liều thuốc cũ'), findsNothing);
        expect(
          fake.adapter.requests.where(
            (r) =>
                r.path == '/api/prescriptions' &&
                r.queryParameters['encounterId'] == 'record',
          ),
          hasLength(1),
        );
        await show(tester, 'Hóa đơn');
        for (final label in [
          'Khám bệnh',
          'Cận lâm sàng',
          'Chuyển khoản',
          'VNPAY',
          'Dịch vụ bổ sung',
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        final bills = tester.widget<VisitInvoices>(find.byType(VisitInvoices));
        expect(
          bills.items.map((b) => b.id),
          unorderedEquals(['first', 'second']),
        );
        expect(find.textContaining('INV-'), findsNothing);
        for (final label in [
          'INV-foreign',
          'INV-wrong',
          'INV-stale',
          'Chi tiết hóa đơn',
        ]) {
          expect(find.text(label), findsNothing);
        }
        final calls = fake.adapter.requests.where((r) => r.path == invoices);
        expect(calls, hasLength(2));
        expect(
          calls.every((r) => r.queryParameters['appointmentId'] == 'current'),
          isTrue,
        );
        await show(tester, 'Hoàn thành');
        expect(find.text('08:23 · 08/11/2026'), findsOneWidget);
        expect(find.text('Tiếp nhận'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'A cancelled visit keeps its reason, without prices or clinical requests',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides[details] = (_) => reply({
        ...appointmentBody(id: 'current', status: 'CANCELLED'),
        'cancellationReason': 'Đã đổi kế hoạch',
      });
      await open(tester, fake);
      await show(tester, 'Đã đổi kế hoạch');
      expect(find.text('Đổi lịch khám'), findsNothing);
      expect(find.text('Chi phí dự kiến'), findsNothing);
      expect(find.text('Hóa đơn'), findsNothing);
      expect(
        fake.adapter.requests.where(
          (r) => r.path.startsWith('/api/medical-records'),
        ),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('When a waiting visit is called its ticket updates in place', (
    tester,
  ) async {
    final fixtures = HomeScenarios()..scenario = HomeScenario.waiting;
    fixtures.fake.overrides[details] = (_) =>
        reply(appointmentBody(id: 'current', status: 'CHECKED_IN'));
    final store = await open(tester, fixtures.fake);
    await show(tester, '201-02');
    expect(find.text('Đang chờ'), findsOneWidget);
    fixtures.scenario = HomeScenario.called;
    store.liveUpdates.invalidate();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Đến lượt của bạn'), findsOneWidget);
    expect(find.text('Giờ gọi lượt'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('When billing fails the medical result is still usable', (
    tester,
  ) async {
    final fake = clinicalVisit();
    fake.overrides[invoices] = (_) => reply({'message': 'Unavailable'}, 503);
    await open(tester, fake);
    await show(tester, 'Phiếu kết quả khám bệnh');
    await show(tester, 'Đặt lịch dùng thuốc');
    await show(tester, 'Hóa đơn');
    expect(find.text('Thử lại'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'A mismatched encounter cannot disclose documents or hide the correct receipts',
    (tester) async {
      final fake = clinicalVisit();
      fake.overrides[records] = (_) => reply({
        'data': {
          'id': 'record',
          'appointmentId': 'current',
          'patientId': 'other',
        },
      });
      await open(tester, fake);
      await show(tester, 'Bạn không có quyền xem dữ liệu này.');
      expect(
        fake.adapter.requests.where((r) => r.path.startsWith('/api/documents')),
        isEmpty,
      );
      await show(tester, 'Dịch vụ bổ sung');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Invoice notice opens the owning appointment instead of billing history',
    (tester) async {
      final fake = clinicalVisit();
      final id = invoiceBody()['id'] as String;
      fake.overrides['/api/notifications/in-app'] = (_) => reply({
        'items': [
          {
            ...noticeBody(read: true, resourceType: 'invoice'),
            'resourceId': id,
            'title': 'Thông báo thanh toán',
            'category': 'BILLING',
          },
        ],
        'page': 1,
        'pageSize': 20,
        'total': 1,
      });
      fake.overrides['$invoices/$id'] = (_) => reply(bill(id));
      await open(tester, fake, notification: true);
      expect(find.text('Chi tiết lịch khám'), findsOneWidget);
      expect(find.text('Chi tiết hóa đơn'), findsNothing);
      await show(tester, 'Phiếu kết quả khám bệnh');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'A detail response for someone else stops all dependent requests',
    (tester) async {
      final fake = clinicalVisit();
      fake.overrides[details] = (_) => reply({
        ...appointmentBody(id: 'current', status: 'COMPLETED'),
        'patientId': 'other',
        'encounterId': 'record',
      });
      await open(tester, fake);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.text('Người khám'), findsNothing);
      expect(
        fake.adapter.requests.where(
          (r) => r.path == invoices || r.path == records,
        ),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Reassignment hides the previous room and keeps the two appointment actions',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides[details] = (_) => reply({
        ...appointmentBody(id: 'current', status: 'REASSIGNMENT_REQUIRED'),
        'roomName': 'Phòng trước đây',
      });
      await open(tester, fake);
      expect(find.text('Đang phân công lại bác sĩ'), findsOneWidget);
      expect(find.text('Phòng trước đây'), findsNothing);
      await show(tester, 'Đổi lịch khám');
      await show(tester, 'Hủy lịch khám');
      expect(find.text('Chi phí dự kiến'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  test('A looping invoice cursor fails safely', () async {
    final fake = FakeApi(persisted: true);
    await fake.api.restoreSession();
    addTearDown(fake.api.close);
    fake.overrides[invoices] = (_) =>
        reply({'items': [], 'nextPageToken': 'loop'});
    await expectLater(
      BillingRepository(fake.api)
          .forVisit(appointmentId: 'current', patientId: owner),
      throwsFormatException,
    );
  });
}
