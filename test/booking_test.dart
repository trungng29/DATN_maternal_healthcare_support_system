import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart';
import 'package:maternal_health_care/features/appointments/models/booking.dart';
import 'package:maternal_health_care/features/appointments/repositories/booking_repository.dart';
import 'package:maternal_health_care/features/appointments/viewmodels/booking_view_model.dart';
import 'package:maternal_health_care/features/appointments/views/booking_screen.dart';

import 'support/fake_api.dart';
import 'support/booking_api.dart';

Future<BookingViewModel> ready(FakeApi fake, {DateTime Function()? now}) async {
  await fake.api.acceptSession(Session.fromJson(sessionBody()));
  final vm = BookingViewModel(BookingRepository(fake.api), now: now);
  await vm.initialize();
  vm.selectService(vm.services.first);
  await vm.next();
  return vm;
}

Future<void> review(BookingViewModel vm) async {
  await vm.selectSlot(vm.slots.first);
  await vm.next();
  expect(vm.step, 3);
}

Future<void> tapBooking(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    170,
    scrollable: find
        .descendant(
          of: find.byType(BookingScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(
    tester.element(find.text(text)),
    alignment: 0.5,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  test('Only active bookable services without blocking notices and with active specialties are offered', () async {
    final fake = FakeApi();
    BookingApiFixture(fake);
    addTearDown(fake.api.close);
    fake.overrides['/api/catalog/services'] = (_) => reply({
      'data': [
        bookingServiceBody(),
        bookingServiceBody(id: 'disabled', enabled: false),
        bookingServiceBody(id: 'draft', status: 'DRAFT'),
        bookingServiceBody(id: 'notice', notice: 'TEMP_SUSPENDED'),
        {...bookingServiceBody(id: 'no-specialty'), 'specialtyId': 'inactive'},
      ],
      'meta': {'total': 5},
    });
    final vm = BookingViewModel(BookingRepository(fake.api));
    addTearDown(vm.dispose);
    await vm.initialize();
    expect(vm.services.map((item) => item.id), [bookingServiceId]);
  });
  test('Fourteen dates start tomorrow in clinic UTC+7 independently of device timezone', () {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    final vm = BookingViewModel(
      BookingRepository(fake.api),
      now: () => DateTime.utc(2026, 11, 29, 20),
    );
    addTearDown(vm.dispose);
    expect(bookingDate(vm.dates.first), '2026-12-01');
    expect(bookingDate(vm.dates.last), '2026-12-14');
    expect(vm.dates.length, 14);
  });
  test(
    'Requested doctor uses actual specialty and the same fee schedule as web',
    () async {
      final fake = FakeApi();
      BookingApiFixture(fake);
      addTearDown(fake.api.close);
      final vm = await ready(fake);
      addTearDown(vm.dispose);
      await vm.selectMode(BookingMode.doctor);
      expect(vm.slots, isEmpty);
      expect(vm.slotsLoading, isFalse);
      await vm.selectDoctor(vm.doctors.single);
      final query = fake.adapter.requests
          .lastWhere((r) => r.path.endsWith('/bookable-slots'))
          .queryParameters;
      expect(query['requestedDoctorId'], bookingDoctorId);
      expect(query.containsKey('requestedRankCode'), isFalse);
      expect(vm.quote?.surcharge, 150000);
      expect(vm.quote?.total, 400000);
      expect(
        fake.adapter.requests.where((r) => r.path.endsWith('/estimate')),
        isEmpty,
      );
      expect(vm.slots.single.clinicStart.hour, 9);
    },
  );
  test('Only explicit confirmation creates a hold then an ONLINE appointment with JWT ownership', () async {
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake);
    addTearDown(fake.api.close);
    final vm = await ready(fake);
    addTearDown(vm.dispose);
    await review(vm);
    expect(fixture.mutations, isEmpty);
    expect(await vm.confirm('  Khám định kỳ  ', profileComplete: true), isTrue);
    final hold = fixture.mutations.first;
    final booking = fixture.mutations.last;
    expect(hold.data['requestedRankCode'], 'BASIC');
    expect(hold.data.containsKey('patientId'), isFalse);
    expect(hold.headers['Idempotency-Key'], isNotEmpty);
    expect(booking.data, {
      'holdId': bookingHoldId,
      'channel': 'ONLINE',
      'reasonForVisit': 'Khám định kỳ',
    });
    expect(vm.created?.code, 'APTM-BOOKING-TEST');
    expect(vm.step, 4);
  });
  test('Incomplete profile cannot create holds or appointments', () async {
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake);
    addTearDown(fake.api.close);
    final vm = await ready(fake);
    addTearDown(vm.dispose);
    await review(vm);
    expect(await vm.confirm('', profileComplete: false), isFalse);
    expect(fixture.mutations, isEmpty);
  });
  test('Expired unsubmitted selection blocks confirmation', () async {
    var clock = DateTime.utc(2026, 11, 29, 2);
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake, now: () => clock);
    addTearDown(fake.api.close);
    final vm = await ready(fake, now: () => clock);
    addTearDown(vm.dispose);
    await review(vm);
    clock = clock.add(const Duration(minutes: 6));
    expect(vm.expired, isTrue);
    expect(await vm.confirm('', profileComplete: true), isFalse);
    expect(fixture.mutations, isEmpty);
  });
  test('An uncertain result retries the same hold, key and immutable notes even after local expiry', () async {
    var clock = DateTime.utc(2026, 11, 29, 2);
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake, now: () => clock);
    addTearDown(fake.api.close);
    var attempts = 0;
    fake.overrides['/api/appointment/appointments'] = (_) =>
        ++attempts == 1 ? reply({}, 503) : reply(fixture.appointment, 201);
    final vm = await ready(fake, now: () => clock);
    addTearDown(vm.dispose);
    await review(vm);
    expect(await vm.confirm('Original notes', profileComplete: true), isFalse);
    expect(vm.canChange, isFalse);
    clock = clock.add(const Duration(minutes: 10));
    expect(await vm.confirm('Changed notes', profileComplete: true), isTrue);
    final requests = fixture.mutations
        .where((r) => r.path.endsWith('/appointments'))
        .toList();
    expect(
      requests[0].headers['Idempotency-Key'],
      requests[1].headers['Idempotency-Key'],
    );
    expect(requests[0].data, requests[1].data);
    expect(requests[1].data['reasonForVisit'], 'Original notes');
    expect(
      fixture.mutations.where((r) => r.path.endsWith('/slot-holds')).length,
      1,
    );
  });
  test(
    'Double confirmation cannot submit concurrently or change selection',
    () async {
      final fake = FakeApi();
      final fixture = BookingApiFixture(fake);
      addTearDown(fake.api.close);
      final release = Completer<void>();
      final started = Completer<void>();
      fake.overrides['/api/appointment/appointments'] = (_) async {
        started.complete();
        await release.future;
        return reply(fixture.appointment, 201);
      };
      final vm = await ready(fake);
      addTearDown(vm.dispose);
      await review(vm);
      final first = vm.confirm('', profileComplete: true);
      await started.future;
      expect(await vm.confirm('', profileComplete: true), isFalse);
      vm.back();
      expect(vm.step, 3);
      release.complete();
      expect(await first, isTrue);
      expect(
        fixture.mutations.where((r) => r.path.endsWith('/appointments')).length,
        1,
      );
    },
  );
  test('A slot conflict returns to time selection without submitting an appointment', () async {
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake);
    addTearDown(fake.api.close);
    fake.overrides['/api/appointment/slot-holds'] = (_) => reply({
      'error': {'code': 'SLOT_NOT_AVAILABLE', 'message': 'Unavailable'},
    }, 409);
    final vm = await ready(fake);
    addTearDown(vm.dispose);
    await review(vm);
    expect(await vm.confirm('', profileComplete: true), isFalse);
    expect(vm.step, 2);
    expect(vm.slot, isNull);
    expect(vm.canChange, isTrue);
    expect(
      fixture.mutations.where((r) => r.path.endsWith('/appointments')),
      isEmpty,
    );
  });
  test(
    'A newly taken slot is invalidated by refresh and loading stops',
    () async {
      final fake = FakeApi();
      final fixture = BookingApiFixture(fake);
      addTearDown(fake.api.close);
      final vm = await ready(fake);
      addTearDown(vm.dispose);
      await vm.selectSlot(vm.slots.first);
      fixture.available = false;
      await vm.loadSlots(background: true);
      expect(vm.slot, isNull);
      expect(vm.slotsLoading, isFalse);
    },
  );
  test(
    'Idempotency headers and request payload survive access-token refresh',
    () async {
      final fake = FakeApi();
      final fixture = BookingApiFixture(fake);
      addTearDown(fake.api.close);
      final vm = await ready(fake);
      addTearDown(vm.dispose);
      await review(vm);
      fake.overrides['/auth/refresh'] = (_) =>
          reply(sessionBody(access: 'booking-access'));
      fake.overrides['/api/appointment/slot-holds'] = (request) =>
          request.headers['Authorization'] == 'Bearer booking-access'
          ? reply({
              'id': bookingHoldId,
              'expiresAt': DateTime.now()
                  .add(const Duration(minutes: 5))
                  .toIso8601String(),
            }, 201)
          : reply({}, 401);
      expect(await vm.confirm('', profileComplete: true), isTrue);
      final requests = fixture.mutations
          .where((request) => request.path.endsWith('/slot-holds'))
          .toList();
      expect(requests.length, 2);
      expect(
        requests[0].headers['Idempotency-Key'],
        requests[1].headers['Idempotency-Key'],
      );
      expect(requests[0].data, requests[1].data);
    },
  );
  test('A definitive eligibility rejection releases the hold and allows profile correction', () async {
    final fake = FakeApi();
    final fixture = BookingApiFixture(fake);
    addTearDown(fake.api.close);
    final vm = await ready(fake);
    addTearDown(vm.dispose);
    await review(vm);
    fake.overrides['/api/appointment/appointments'] = (_) => reply({
      'error': {
        'code': 'PATIENT_NOT_ELIGIBLE',
        'message': 'Patient not eligible',
      },
    }, 422);
    expect(await vm.confirm('', profileComplete: true), isFalse);
    expect(vm.canChange, isTrue);
    expect(fixture.mutations.last.method, 'DELETE');
    expect(vm.error, contains('Hồ sơ'));
  });
  test('Old slot responses cannot replace the newly selected date', () async {
    final fake = FakeApi();
    BookingApiFixture(fake);
    addTearDown(fake.api.close);
    final vm = await ready(fake);
    addTearDown(vm.dispose);
    final firstDate = vm.date;
    final nextDate = bookingDate(vm.dates[1]);
    final started = Completer<void>();
    final release = Completer<void>();
    fake.overrides['/api/appointment/bookable-slots'] = (request) async {
      final date = (request.queryParameters['from'] as String).substring(0, 10);
      if (date == firstDate) {
        started.complete();
        await release.future;
      }
      return reply({
        'items': [bookingSlotBody(date: date)],
      });
    };
    final old = vm.loadSlots();
    await started.future;
    await vm.selectDate(nextDate);
    release.complete();
    await old;
    expect(bookingDate(vm.slots.single.clinicStart), nextDate);
    expect(vm.slotsLoading, isFalse);
  });
  test(
    'A missing catalog price blocks confirmation rather than inventing a total',
    () async {
      final fake = FakeApi();
      final fixture = BookingApiFixture(fake);
      addTearDown(fake.api.close);
      final vm = await ready(fake);
      addTearDown(vm.dispose);
      vm.selectService(
        BookingService.fromJson({...bookingServiceBody(), 'prices': []}),
      );
      await vm.next();
      await vm.selectSlot(vm.slots.first);
      await vm.next();
      expect(vm.step, 2);
      expect(vm.quote, isNull);
      expect(fixture.mutations, isEmpty);
    },
  );
  testWidgets(
    'Service catalog paginates six cards and retains the booking draft across sub-tabs',
    (tester) async {
      final fake = FakeApi(persisted: true);
      BookingApiFixture(fake);
      fake.overrides['/api/catalog/services'] = (_) => reply({
        'data': [
          for (var index = 1; index <= 7; index++)
            {
              ...bookingServiceBody(
                id: '00000000-0000-4000-8000-${index.toString().padLeft(12, '0')}',
              ),
              'name': 'Service $index',
            },
        ],
        'meta': {'total': 7},
      });
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Lịch khám'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đặt lịch khám'));
      await tester.pumpAndSettle();
      expect(find.text('Service 7'), findsNothing);
      final nextPage = find.byTooltip('Trang dịch vụ sau');
      await tester.scrollUntilVisible(
        nextPage,
        200,
        scrollable: find
            .descendant(
              of: find.byType(BookingScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(nextPage), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(nextPage);
      await tester.pumpAndSettle();
      await tapBooking(tester, 'Service 7');
      await tester.tap(find.text('Lịch của tôi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tiếp tục đặt lịch'));
      await tester.pumpAndSettle();
      expect(find.text('Service 7'), findsOneWidget);
      final button = find.widgetWithText(
        ElevatedButton,
        'Chọn bác sĩ và thời gian',
      );
      expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
      expect(button.hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Compact-phone booking sub-tab follows service, time, confirmation and appointment ticket',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = FakeApi(persisted: true);
      final fixture = BookingApiFixture(fake);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Lịch khám'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đặt lịch khám'));
      await tester.pumpAndSettle();
      await tapBooking(tester, 'Khám thai định kỳ');
      await tapBooking(tester, 'Chọn bác sĩ và thời gian');
      await tapBooking(tester, '09:00 – 09:30');
      await tapBooking(tester, 'Kiểm tra thông tin');
      expect(fixture.mutations, isEmpty);
      await tapBooking(tester, 'Xác nhận đặt lịch khám');
      expect(find.text('Đặt lịch thành công'), findsOneWidget);
      expect(find.text('APTM-BOOKING-TEST'), findsOneWidget);
      final store = tester
          .widget<BookingScreen>(find.byType(BookingScreen))
          .store;
      final changed = {
        ...fixture.appointment,
        'startAt': '2027-06-18T03:30:00.000Z',
        'endAt': '2027-06-18T04:00:00.000Z',
      };
      fake.overrides['/api/appointment/appointments/$bookedAppointmentId'] = (
        _,
      ) => reply(changed);
      store.liveUpdates.invalidate();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Lịch hẹn đã thay đổi'), findsOneWidget);
      await tapBooking(tester, 'Xem chi tiết lịch hẹn');
      changed['status'] = 'CANCELLED';
      changed['cancellationReason'] = 'Đã hủy tại quầy';
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Đặt lịch thành công'), findsNothing);
      expect(find.text('Đã hủy'), findsWidgets);
      expect(find.text('Đã hủy tại quầy'), findsOneWidget);
      expect(find.text('Chi phí dự kiến'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
