import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/core/config/guide_config.dart';
import 'package:maternal_health_care/features/chat/views/chat_screen.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';
import 'package:maternal_health_care/features/health/services/medication_alarms.dart';
import 'package:maternal_health_care/features/appointments/views/appointment_detail_screen.dart';
import 'package:maternal_health_care/features/home/models/home_overview.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';
import 'support/home_scenarios.dart';

void main() {
  late HomeScenarios fixtures;
  late AppStore store;
  Future<void> start(WidgetTester tester, HomeScenario scenario) async {
    fixtures = HomeScenarios()..scenario = scenario;
    store = AppStore(api: fixtures.fake.api, enablePush: false);
    await tester.pumpWidget(MaternalHealthCareApp(store: store));
    await tester.pumpAndSettle();
  }

  Future<void> change(WidgetTester tester, HomeScenario scenario) async {
    final task = fixtures.change(store, scenario);
    await tester.pumpAndSettle();
    await task;
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final item = find.text(text);
    if (item.hitTestable().evaluate().isEmpty) await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  test('The guide always goes to a public path and releases require HTTPS', () {
    expect(
      pregnancyGuideUri(
        origin: 'https://web.example/',
        release: true,
      ).toString(),
      'https://web.example/cam-nang-thai-ky',
    );
    for (final origin in [
      '',
      'http://test',
      'https://test/?token=a',
      'https://user@test',
      'https://test/login',
      'file:///test',
    ]) {
      expect(pregnancyGuideUri(origin: origin, release: true), isNull);
    }
  });

  test('Clinic day and priority do not depend on device time zone', () {
    final now = DateTime.utc(2026, 12, 16, 17);
    final api = HomeScenarios(instant: now);
    final latest = Appointment.fromJson(api.visit('past', 'COMPLETED', 0));
    final today = Appointment.fromJson(api.visit('booked', 'BOOKED', 0));
    final next = Appointment.fromJson(api.visit('next', 'BOOKED', 1));
    HomeOverview view(Appointment item, {QueueJourney? journey}) =>
        HomeOverview(
          now: now,
          journey: journey,
          latest: latest,
          upcoming: item,
        );
    expect(view(today).focus, HomeFocus.scheduled);
    expect(view(today).dayLabel, 'Thứ Năm, 17 tháng 12');
    expect(view(next).focus, HomeFocus.completed);
    expect(view(next).appointmentDay, 'Ngày mai · 18/12/2026');
    final active = QueueJourney.fromJson({
      'id': 'j',
      'state': 'JOURNEY_STATE_ACTIVE',
      'appointmentId': 'booked',
      'tickets': [],
    });
    expect(view(today, journey: active).next, isNull);
    expect(view(next, journey: active).next?.id, 'next');
    expect(view(today, journey: active).focus, HomeFocus.journey);
    expect(view(today, journey: active).progress.single.time, isNull);
  });

  testWidgets('The introduction and suggested chat never auto-submit', (
    tester,
  ) async {
    await start(tester, HomeScenario.first);
    await tap(tester, 'Lần đầu đến Tâm An?');
    expect(find.text('2. Đến quầy tiếp đón'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, ChatScreen.firstVisit);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, ChatScreen.firstVisit);
    expect(find.text('Bạn muốn tìm hiểu điều gì?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Câu hỏi đã sửa');
    expect(field.controller!.text, 'Câu hỏi đã sửa');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Appointment code sheet removes a withdrawn code and hides a stale doctor',
    (tester) async {
      await start(tester, HomeScenario.scheduled);
      expect(find.text('APT-DEMO-001'), findsNothing);
      await tap(tester, 'Mở mã lịch hẹn');
      expect(find.text('APT-DEMO-001'), findsOneWidget);
      await change(tester, HomeScenario.first);
      expect(find.text('APT-DEMO-001'), findsNothing);
      expect(find.textContaining('Lượt hẹn đã thay đổi'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await change(tester, HomeScenario.reassigned);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Đang phân công lại bác sĩ'), findsOneWidget);
      expect(find.textContaining('BS. Trần Mai'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('A history failure preserves the next booking and is retryable', (
    tester,
  ) async {
    await start(tester, HomeScenario.combined);
    await change(tester, HomeScenario.unavailable);
    expect(find.text('Xem hồ sơ lần khám'), findsNothing);
    expect(find.text('Chi tiết lịch khám'), findsOneWidget);
    expect(find.text('Chưa cập nhật được lịch sử khám.'), findsOneWidget);
    expect(find.text('Lần đầu đến Tâm An?'), findsNothing);
    await change(tester, HomeScenario.first);
    expect(find.text('Chưa cập nhật được lịch sử khám.'), findsNothing);
    expect(find.text('Lần đầu đến Tâm An?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'A completed visit without reminders keeps history and booking accessible',
    (tester) async {
      await start(tester, HomeScenario.completedWithoutDoses);
      expect(find.text('Xem hồ sơ lần khám'), findsOneWidget);
      expect(find.text('Đặt lịch khám'), findsOneWidget);
      expect(find.text('Lịch thuốc hôm nay'), findsNothing);
      expect(find.text(ChatScreen.followUp), findsOneWidget);
      expect(find.text(ChatScreen.milestones), findsOneWidget);
      await tap(tester, 'Lịch sử khám');
      expect(store.appointmentStatus, 'COMPLETED');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Queue events are timed and the home screen never displays fees',
    (tester) async {
      await start(tester, HomeScenario.waiting);
      expect(find.text('14:35'), findsOneWidget);
      expect(find.text('14:49'), findsNothing);
      expect(find.textContaining('Chi phí chưa trả'), findsNothing);
      await change(tester, HomeScenario.called);
      expect(find.text('201-02 · P.201'), findsOneWidget);
      expect(find.text('14:49'), findsOneWidget);
      expect(find.text('Đến lượt của bạn · 201-02'), findsNothing);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Đến lượt của bạn · 201-02'), findsOneWidget);
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Đến lượt của bạn · 201-02'), findsNothing);
      await change(tester, HomeScenario.combined);
      expect(find.text('Xem hồ sơ lần khám'), findsOneWidget);
      expect(find.text('Lịch khám tiếp theo'), findsOneWidget);
      expect(find.textContaining('Chi phí chưa trả'), findsNothing);
      expect(find.text('201-02 · P.201'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Last visit opens its results in one tap and history opens the completed filter',
    (tester) async {
      await start(tester, HomeScenario.returning);
      expect(find.text('Lần khám gần nhất'), findsOneWidget);
      expect(
        fixtures.fake.adapter.requests.any(
          (r) => r.path.contains('/encounters'),
        ),
        isFalse,
      );
      await tap(tester, 'Khám thai định kỳ');
      expect(
        tester
            .widget<AppointmentDetailScreen>(
              find.byType(AppointmentDetailScreen),
            )
            .appointment
            ?.id,
        'past',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, 'Xem lịch sử');
      expect(store.appointmentStatus, 'COMPLETED');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Dose times roll over in Vietnam and keep drug names inside the sheet',
    (tester) async {
      await start(tester, HomeScenario.completed);
      final day = clinicMidnight(fixtures.now);
      final today = store.today;
      expect(today.nextAt(day.add(const Duration(hours: 8))), '08:00');
      expect(
        today.nextAt(day.add(const Duration(hours: 8, minutes: 1))),
        '14:00',
      );
      expect(today.groupsAt(day)['08:00'], hasLength(2));
      expect(
        today.nextAt(day.add(const Duration(hours: 23, minutes: 56))),
        isNull,
      );
      expect(today.groupsAt(day.add(const Duration(days: 1))), isEmpty);
      expect(find.textContaining('Thuốc minh họa'), findsNothing);
      today.access = ReminderAccess.blocked;
      today.emit();
      await tester.pumpAndSettle();
      await tap(tester, 'Thông báo đang tắt trên thiết bị');
      expect(find.text('08:00'), findsOneWidget);
      expect(find.textContaining('Thuốc minh họa A'), findsNWidgets(3));
      expect(find.text('Kiểm tra quyền nhắc thuốc'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Failed schedule refresh distinguishes cached entries from an empty day',
    (tester) async {
      await start(tester, HomeScenario.completed);
      fixtures.fake.overrides[HealthRepository.schedules] = (_) =>
          reply({}, 503);
      await change(tester, HomeScenario.completed);
      expect(
        find.text('Chưa cập nhật được lịch thuốc hôm nay.'),
        findsOneWidget,
      );
      expect(find.text('Chưa xác nhận được lịch mới'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('Every overview state fits at $width dp with large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 730);
      tester.platformDispatcher.textScaleFactorTestValue = width == 320
          ? 1.6
          : 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester, HomeScenario.first);
      for (final scenario in HomeScenario.values) {
        await change(tester, scenario);
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(find.text('Hỏi trợ lý Tâm An'), findsOneWidget);
        expect(tester.takeException(), isNull);
        scroll.position.jumpTo(0);
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
