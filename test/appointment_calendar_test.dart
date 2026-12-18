import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/features/appointments/repositories/appointment_repository.dart';
import 'package:maternal_health_care/core/widgets/auto_refresh.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/features/appointments/models/appointment_calendar.dart';
import 'package:maternal_health_care/features/appointments/viewmodels/appointment_calendar_view_model.dart';
import 'package:maternal_health_care/features/appointments/views/appointments_screen.dart';
import 'package:maternal_health_care/features/appointments/views/appointment_calendar_screen.dart';

import 'support/fake_api.dart';

Map<String, dynamic> event(
  String id,
  DateTime day, {
  int hour = 8,
  int minute = 0,
  int duration = 30,
  String status = 'BOOKED',
}) {
  final start = hospitalMidnightUtc(day)
      .add(Duration(hours: hour, minutes: minute));
  return {
    ...appointmentBody(id: id, status: status),
    'startAt': start.toIso8601String(),
    'endAt': start.add(Duration(minutes: duration)).toIso8601String(),
    'pricing': {
      'serviceName': 'Dịch vụ $id',
      'currency': 'VND',
      'estimatedTotalMinor': 250000,
    },
  };
}

Future<(FakeApi, AppointmentCalendarViewModel)> fixture() async {
  final fake = FakeApi();
  await fake.api.acceptSession(Session.fromJson(sessionBody()));
  final vm = AppointmentCalendarViewModel(
    AppointmentRepository(fake.api),
    now: () => DateTime.parse('2026-11-29T18:00:00Z'),
  );
  addTearDown(() {
    vm.dispose();
    fake.api.close();
  });
  return (fake, vm);
}

Future<void> mountHistory(
  WidgetTester tester,
  FakeApi fake, {
  double scale = 1,
  ValueChanged<Appointment>? onAppointment,
  GlobalKey? boundary,
}) async {
  final store = AppStore(api: fake.api);
  await tester.pumpWidget(
    _HistoryOwner(
      store: store,
      child: MaterialApp(
        theme: buildTheme(),
        navigatorObservers: [appRouteObserver],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(
          key: boundary,
          child: Scaffold(
            body: SafeArea(
              child: AnimatedBuilder(
                animation: store,
                builder: (context, _) => AppointmentsScreen(
                  active: true,
                  hasDraft: false,
                  onBook: () {},
                  store: store,
                  onAppointment: onAppointment ?? (_) {},
                  onNotifications: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _HistoryOwner extends StatefulWidget {
  const _HistoryOwner({required this.store, required this.child});
  final AppStore store;
  final Widget child;
  @override
  State<_HistoryOwner> createState() => _HistoryOwnerState();
}

class _HistoryOwnerState extends State<_HistoryOwner> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.initialize());
  }

  @override
  void dispose() {
    widget.store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  test('Hospital week uses UTC+7 across Sunday, month and year boundaries', () {
    expect(
      hospitalDay(DateTime.parse('2026-11-29T18:00:00Z')),
      DateTime.utc(2026, 11, 30),
    );
    expect(
      mondayOf(hospitalDay(DateTime.parse('2026-11-29T16:59:59Z'))),
      DateTime.utc(2026, 11, 23),
    );
    expect(mondayOf(DateTime.utc(2027, 1, 1)), DateTime.utc(2026, 12, 28));
    expect(
      hospitalMidnightUtc(DateTime.utc(2026, 11, 30)),
      DateTime.parse('2026-11-29T17:00:00Z'),
    );
  });

  test('Calendar queries the whole week and all pages independently of history pagination', () async {
    final (fake, vm) = await fixture();
    var pages = 0;
    fake.overrides['/api/appointment/appointments'] = (request) {
      pages++;
      expect(request.queryParameters['from'], '2026-11-29T17:00:00.000Z');
      expect(request.queryParameters['to'], '2026-12-06T16:59:59.999Z');
      expect(request.queryParameters['status'], 'BOOKED');
      expect(request.queryParameters['limit'], 100);
      expect(request.queryParameters.containsKey('patientId'), isFalse);
      return reply({
        'items': request.queryParameters['cursor'] == null
            ? [
                event('first', vm.week),
                event('outside', vm.week.subtract(const Duration(days: 1))),
                event('cancelled', vm.week, status: 'CANCELLED'),
              ]
            : [
                event('first', vm.week),
                event('later', vm.week.add(const Duration(days: 6)), hour: 23),
              ],
        'nextPageToken': request.queryParameters['cursor'] == null
            ? 'next-calendar-page'
            : null,
      });
    };
    await vm.selectStatus('BOOKED');
    expect(pages, 2);
    expect(vm.items.map((item) => item.id), ['first', 'later']);
    expect(vm.loaded, isTrue);
    expect(vm.error, isNull);
  });

  test(
    'A page failure never presents an incomplete week as complete or empty',
    () async {
      final (fake, vm) = await fixture();
      fake.overrides['/api/appointment/appointments'] = (request) =>
          request.queryParameters['cursor'] == null
          ? reply({
              'items': [event('first', vm.week)],
              'nextPageToken': 'next',
            })
          : reply({}, 503);
      await vm.load();
      expect(vm.loaded, isFalse);
      expect(vm.items, isEmpty);
      expect(vm.error, isNotNull);
      expect(vm.loading, isFalse);
    },
  );

  test(
    'A slow response for an old week cannot replace the newly selected week',
    () async {
      final (fake, vm) = await fixture();
      final old = Completer<ResponseBody>();
      final firstWeek = vm.week;
      fake.overrides['/api/appointment/appointments'] = (request) =>
          request.queryParameters['from'] == '2026-11-29T17:00:00.000Z'
          ? old.future
          : reply({
              'items': [event('new', firstWeek.add(const Duration(days: 7)))],
              'nextPageToken': null,
            });
      final pending = vm.load();
      await vm.showWeek(firstWeek.add(const Duration(days: 7)));
      old.complete(
        reply({
          'items': [event('old', firstWeek)],
          'nextPageToken': null,
        }),
      );
      await pending;
      expect(vm.items.single.id, 'new');
      expect(vm.week, firstWeek.add(const Duration(days: 7)));
      expect(vm.loading, isFalse);
    },
  );

  test(
    'Background failure retains the week and a later refresh reconciles it',
    () async {
      final (fake, vm) = await fixture();
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [event('before', vm.week)],
        'nextPageToken': null,
      });
      await vm.load();
      fake.overrides['/api/appointment/appointments'] = (_) => reply({}, 503);
      await vm.load(background: true);
      expect(vm.items.single.id, 'before');
      expect(vm.loaded, isTrue);
      expect(vm.error, isNotNull);
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [event('after', vm.week)],
        'nextPageToken': null,
      });
      await vm.load(background: true);
      expect(vm.items.single.id, 'after');
      expect(vm.error, isNull);
    },
  );

  test('Changing a hidden filter invalidates an in-flight request without blocking reactivation', () async {
    final (fake, vm) = await fixture();
    final old = Completer<ResponseBody>();
    fake.overrides['/api/appointment/appointments'] = (_) => old.future;
    final pending = vm.load();
    await vm.selectStatus('CANCELLED', refresh: false);
    old.complete(
      reply({
        'items': [event('old', vm.week)],
        'nextPageToken': null,
      }),
    );
    await pending;
    fake.overrides['/api/appointment/appointments'] = (request) {
      expect(request.queryParameters['status'], 'CANCELLED');
      return reply({
        'items': [event('filtered', vm.week, status: 'CANCELLED')],
        'nextPageToken': null,
      });
    };
    await vm.load(background: true);
    expect(vm.items.single.id, 'filtered');
  });

  test('Overlap lanes preserve real duration and keep back-to-back appointments in one lane', () {
    final day = DateTime.utc(2026, 11, 30);
    final entries = timetableEntries([
      Appointment.fromJson(event('a', day, hour: 9, duration: 60)),
      Appointment.fromJson(event('b', day, hour: 9, minute: 30)),
      Appointment.fromJson(event('c', day, hour: 10)),
      Appointment.fromJson(
        event('other-day', day.add(const Duration(days: 1))),
      ),
    ], day);
    expect(entries.map((entry) => entry.appointment.id), ['a', 'b', 'c']);
    expect(entries.map((entry) => entry.column), [0, 1, 0]);
    expect(entries.map((entry) => entry.columns), [2, 2, 1]);
    expect(entries[1].startMinute, 570);
    expect(entries[1].endMinute, 600);
  });

  testWidgets(
    'List cards show hospital time, open the selected visit and hide stale rooms during reassignment',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final fake = FakeApi(persisted: true);
      final body = event(
        'new',
        hospitalDay(DateTime.now()),
        hour: 17,
        minute: 30,
        status: 'REASSIGNMENT_REQUIRED',
      )..['roomName'] = 'Phòng khám cũ';
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [body],
      });
      Appointment? opened;
      await mountHistory(
        tester,
        fake,
        scale: 1.6,
        onAppointment: (a) => opened = a,
      );
      expect(find.text('1 lịch hẹn'), findsOneWidget);
      expect(find.text('17:30 – 18:00'), findsOneWidget);
      expect(find.text('Đang phân công lại bác sĩ'), findsOneWidget);
      expect(find.text('Phòng khám cũ'), findsNothing);
      await tester.ensureVisible(find.text('Chi tiết'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chi tiết'));
      expect(opened?.id, 'new');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'History remains the default and the timetable opens details at 320px',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final day = hospitalDay(DateTime.now());
      final fake = FakeApi(persisted: true);
      final body = event('visit', day, hour: 7);
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [body],
        'nextPageToken': null,
      });
      Appointment? opened;
      final boundary = GlobalKey();
      await mountHistory(
        tester,
        fake,
        boundary: boundary,
        onAppointment: (item) => opened = item,
      );
      expect(find.text('Dịch vụ visit'), findsOneWidget);
      expect(
        fake.adapter.requests.where(
          (request) => request.queryParameters.containsKey('to'),
        ),
        isEmpty,
      );
      await tester.tap(find.text('Lịch tuần'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('appointment-week-grid')),
        findsOneWidget,
      );
      expect(
        find.text('1 lịch khám trong tuần · Giờ Việt Nam (UTC+7)'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('calendar-entry-visit')),
        120,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage();
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('build/timetable-compact-preview.png')
              .writeAsBytes(data.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
      await tester.tap(find.byKey(const ValueKey('calendar-entry-visit')));
      expect(opened?.id, 'visit');
      await tester.tap(find.text('Danh sách'));
      await tester.pumpAndSettle();
      expect(find.text('Dịch vụ visit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Timetable refreshes while visible, pauses in list mode, and refreshes when reopened',
    (tester) async {
      final fake = FakeApi(persisted: true);
      final day = hospitalDay(DateTime.now());
      var changed = false;
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [event(changed ? 'updated' : 'original', day, hour: 7)],
        'nextPageToken': null,
      });
      await mountHistory(tester, fake);
      await tester.tap(find.text('Lịch tuần'));
      await tester.pumpAndSettle();
      int count() => fake.adapter.requests
          .where((r) => r.queryParameters.containsKey('to'))
          .length;
      final first = count();
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(count(), greaterThan(first));
      await tester.tap(find.text('Danh sách'));
      await tester.pumpAndSettle();
      final hidden = count();
      changed = true;
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(count(), hidden);
      await tester.tap(find.text('Lịch tuần'));
      await tester.pumpAndSettle();
      expect(count(), greaterThan(hidden));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('calendar-entry-updated')),
        100,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.byKey(const ValueKey('calendar-entry-updated')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-entry-original')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Week navigation, today, status filtering and empty states work with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = FakeApi(persisted: true);
      final today = hospitalDay(DateTime.now());
      final week = mondayOf(today);
      fake.overrides['/api/appointment/appointments'] = (request) {
        final isCurrentWeek =
            request.queryParameters['from'] ==
            hospitalMidnightUtc(week).toIso8601String();
        final visible =
            request.queryParameters['to'] == null ||
            (isCurrentWeek && request.queryParameters['status'] == null);
        return reply({
          'items': visible
              ? [
                  event('visit', today, hour: 7),
                  event('overlap', today, hour: 7, minute: 15),
                ]
              : [],
          'nextPageToken': null,
        });
      };
      await mountHistory(tester, fake, scale: 1.4);
      await tester.tap(find.text('Lịch tuần'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Tuần sau'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tuần này chưa có lịch khám'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Tuần này chưa có lịch khám'), findsOneWidget);
      expect(
        fake.adapter.requests
            .lastWhere((r) => r.queryParameters.containsKey('to'))
            .queryParameters['from'],
        hospitalMidnightUtc(week.add(const Duration(days: 7)))
            .toIso8601String(),
      );
      await tester.scrollUntilVisible(
        find.text('Hôm nay'),
        -100,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hôm nay'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('appointment-week-grid')),
        100,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('appointment-week-grid')),
        findsOneWidget,
      );
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      final bookedChip = find.text('Đã đặt lịch').last;
      await tester.tap(bookedChip);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tuần này chưa có lịch khám'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(AppointmentCalendarScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Tuần này chưa có lịch khám'), findsOneWidget);
      expect(
        fake.adapter.requests
            .lastWhere((r) => r.queryParameters.containsKey('to'))
            .queryParameters['status'],
        'BOOKED',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
