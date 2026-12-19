import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/main.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/health/repositories/health_repository.dart';
import 'package:maternal_health_care/features/health/services/medication_alarms.dart';
import 'package:maternal_health_care/features/notifications/repositories/live_updates_repository.dart';

import 'support/fake_api.dart';

MedicationSlot slot(
  String time, {
  String start = '2026-12-17',
  String end = '2026-12-18',
  String name = 'QA',
}) => (time: time, start: start, end: end, name: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'SSE appointment frames are independent of inbox frames and bad JSON',
    () async {
      final bytes = utf8.encode(
        ': heartbeat\r\n\r\ndata: invalid\n\ndata: {"eventType":"ignore"}\n\n'
        'data: {"eventType":"appointment.rescheduled",\r\ndata: "note":"Đổi ngày"}\r\n\r\n'
        'data: {"eventType":"appointment.completed"}\n\n',
      );
      final events = LiveUpdatesRepository.appointmentChanges(
        Stream.fromIterable(bytes.map((b) => [b])),
      );
      expect(await events.length, 2);
    },
  );
  test('Clinic day changes at midnight UTC+7, not UTC midnight', () {
    final instant = DateTime.utc(2026, 12, 17, 17);
    expect(clinicMidnight(instant), instant);
    expect(
      isClinicToday(instant.subtract(const Duration(seconds: 1)), now: instant),
      isFalse,
    );
    expect(
      isClinicToday(instant.add(const Duration(hours: 23)), now: instant),
      isTrue,
    );
  });
  test(
    'One reminder per minute and no elapsed, malformed or expired doses',
    () {
      final result = reminderTimes([
        slot('21:45'),
        slot('21:45', name: 'Other'),
        slot('21:44'),
        slot('25:00'),
        slot('08:61'),
        slot('03:00', end: '2026-12-16'),
      ], DateTime.utc(2026, 12, 17, 14, 44));
      expect(result, [
        DateTime.utc(2026, 12, 17, 14, 45),
        DateTime.utc(2026, 12, 18, 14, 44),
        DateTime.utc(2026, 12, 18, 14, 45),
      ]);
    },
  );
  test(
    'Only finite dates including final day and future midnight are scheduled',
    () {
      final times = reminderTimes([
        slot('00:00', start: '2026-12-18'),
      ], DateTime.utc(2026, 12, 17, 16, 59));
      expect(times, [DateTime.utc(2026, 12, 17, 17)]);
      expect(reminderTimes([slot('00:00')], times.first), isEmpty);
    },
  );
  test(
    'Long plans are bounded and keep the earliest minutes across medicines',
    () {
      final times = reminderTimes([
        slot('21:30', end: '2200-12-18'),
        slot('08:00', end: '2200-12-18'),
      ], DateTime.utc(2026, 12, 16, 17));
      expect(times, hasLength(maxReminders + 1));
      expect(times.first, DateTime.utc(2026, 12, 17, 1));
      expect(times[1], DateTime.utc(2026, 12, 17, 14, 30));
    },
  );

  group('Android medication channel', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final pending = <int, Map>{};
    final removed = <int>[];
    late bool exact, allowed;
    late MedicationAlarms alarms;
    final future = [
      slot(
        '10:00',
        start: '2099-07-17',
        end: '2099-07-17',
        name: 'Private medicine',
      ),
    ];
    setUp(() {
      exact = allowed = true;
      pending.clear();
      removed.clear();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      FlutterSecureStorage.setMockInitialValues({});
      alarms = MedicationAlarms();
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'areNotificationsEnabled':
            return allowed;
          case 'canScheduleExactNotifications':
            return exact;
          case 'getNotificationChannels':
            return [];
          case 'getActiveNotifications':
            return [
              {'id': 8, 'channelId': 'taman_medication_v1'},
              {'id': 9, 'channelId': 'antam_updates'},
            ];
          case 'pendingNotificationRequests':
            return pending.values.toList();
          case 'zonedSchedule':
            final m = call.arguments as Map;
            pending[m['id']] = m;
            return null;
          case 'cancel':
            final id = call.arguments['id'] as int;
            removed.add(id);
            pending.remove(id);
            return null;
          default:
            throw StateError(call.method);
        }
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));
    test('No device permission means no device alarm', () async {
      allowed = false;
      expect(
        await alarms.sync('QA', future, enable: true),
        ReminderAccess.blocked,
      );
      expect(pending, isEmpty);
    });
    test('Restricted permission falls back and granting it replaces the pending alarm', () async {
      exact = false;
      expect(
        await alarms.sync('QA', future, enable: true),
        ReminderAccess.imprecise,
      );
      expect(pending.length, 1);
      expect(
        pending.values.single.toString(),
        isNot(contains('Private medicine')),
      );
      exact = true;
      expect(await alarms.sync('QA', future), ReminderAccess.ready);
      expect(removed, [pending.keys.single]);
      await alarms.sync('QA', future);
      expect(removed, hasLength(1));
      expect(pending, hasLength(1));
    });
    test(
      'Delete cancels reminders only, preserving unrelated notifications',
      () async {
        pending[18] = {'id': 18, 'payload': 'payment'};
        await alarms.sync('QA', future, enable: true);
        expect(pending.length, 2);
        await alarms.sync('QA', []);
        expect(pending.keys, [18]);
        expect(removed, contains(8));
        expect(removed, isNot(contains(9)));
      },
    );
    test(
      'Logout serializes behind a late save and clears the device preference',
      () async {
        await Future.wait([
          alarms.sync('QA', future, enable: true),
          alarms.clear(),
        ]);
        expect(pending, isEmpty);
        expect(await alarms.enabled('QA'), isFalse);
        expect(await alarms.sync('other', future), ReminderAccess.off);
      },
    );
  });
  testWidgets(
    'Called ticket surfaces on Profile, dismisses once and reappears for a fresh call',
    (tester) async {
      final fake = FakeApi(persisted: true);
      var version = 1;
      var state = 'WAITING';
      fake.overrides['/api/queue/me/journeys/active'] = (_) => reply({
        'data': {
          'id': 'journey',
          'state': 'JOURNEY_STATE_ACTIVE',
          'version': version,
          'tickets': [
            {
              'id': 'ticket',
              'ticketCode': '201-02',
              'stageCode': 'CONSULTATION',
              'roomCode': 'P.201',
              'state': 'TICKET_STATE_$state',
              'version': version,
            },
          ],
        },
      });
      final store = AppStore(api: fake.api);
      await tester.pumpWidget(MaternalHealthCareApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      final banner = find.text('Đến lượt của bạn · 201-02');
      expect(banner, findsNothing);
      Future<void> event() async {
        store.liveUpdates.invalidate();
        await tester.pump(const Duration(milliseconds: 305));
        await tester.pumpAndSettle();
      }

      state = 'CALLED';
      version++;
      await event();
      expect(banner, findsOneWidget);
      await tester.tap(find.byTooltip('Đóng thông báo gọi số'));
      await event();
      expect(banner, findsNothing);
      version++;
      await event();
      expect(banner, findsOneWidget);
      await tester.tap(banner);
      await tester.pumpAndSettle();
      expect(find.text('Lượt khám của bạn'), findsOneWidget);
      expect(banner, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
