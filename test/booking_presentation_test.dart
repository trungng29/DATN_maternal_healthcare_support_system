import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/appointments/models/booking.dart';
import 'package:maternal_health_care/features/appointments/widgets/booking_controls.dart';
import 'package:maternal_health_care/features/appointments/widgets/appointment_tile.dart';
import 'package:maternal_health_care/features/queue/widgets/queue_card.dart';

import 'support/booking_api.dart';
import 'support/fake_api.dart';

QueueTicket ticket(String state, int time) => QueueTicket(
  id: '$time',
  code: '201-02',
  room: 'P.201',
  stage: 'CONSULTATION',
  state: 'TICKET_STATE_$state',
  version: '1',
  enqueuedAt: DateTime.utc(2026, 12, 17, 9, time),
);
QueueJourney journey(List<QueueTicket> items) => QueueJourney(
  id: 'journey',
  appointmentId: 'current',
  state: 'JOURNEY_STATE_ACTIVE',
  version: '1',
  tickets: items,
);

void main() {
  testWidgets('A queue number is visible only on the matching open visit', (
    tester,
  ) async {
    final current = journey([ticket('CALLED', 1)]);
    for (final row in [
      ('current', 'CHECKED_IN', true),
      ('another', 'CHECKED_IN', false),
      ('current', 'COMPLETED', false),
      ('current', 'IN_CLINICAL_CARE', true),
    ]) {
      final item = Appointment.fromJson(
        appointmentBody(id: row.$1, status: row.$2),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [AppointmentTile(item, onTap: () {}, journey: current)],
            ),
          ),
        ),
      );
      expect(
        find.textContaining('201-02'),
        row.$3 ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    }
  });

  test(
    'Display keeps the latest outcome but only a live call has priority',
    () {
      final skipped = ticket('SKIPPED', 5);
      final previous = ticket('COMPLETED', 1);
      final closed = journey([skipped, previous]);
      expect(closed.activeTicket, isNull);
      expect(closed.displayTicket, skipped);
      final called = ticket('CALLED', 2);
      final current = journey([skipped, ticket('WAITING', 6), called]);
      expect(current.activeTicket, called);
      expect(current.displayTicket, called);
      expect(journey([]).displayTicket, isNull);
    },
  );

  testWidgets(
    'Waiting for a number and terminal states show distinct guidance',
    (tester) async {
      for (final entry in {
        '': 'Đã tiếp nhận tại phòng khám',
        'SKIPPED': 'bỏ qua',
        'CANCELLED': 'đã bị hủy',
        'COMPLETED': 'Đã hoàn thành bước này',
      }.entries) {
        final current = journey([
          if (entry.key.isNotEmpty) ticket(entry.key, 2),
        ]);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(children: [QueueTimeline(journey: current)]),
            ),
          ),
        );
        expect(find.textContaining(entry.value), findsOneWidget);
        expect(find.text('Chờ thông tin tiếp nhận'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Date picker crosses the year boundary and returns to first week',
    (tester) async {
      final days = List.generate(14, (i) => DateTime.utc(2026, 12, 27 + i));
      String selected = bookingDate(days.first);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, refresh) => BookingDays(
                days: days,
                selected: selected,
                onChanged: (value) => refresh(() => selected = value),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('7 ngày sau'));
      await tester.pumpAndSettle();
      expect(selected, '2027-01-03');
      await tester.tap(find.byKey(const ValueKey('booking-day-2027-01-09')));
      await tester.pumpAndSettle();
      expect(selected, '2027-01-09');
      await tester.tap(find.byTooltip('7 ngày trước'));
      await tester.pumpAndSettle();
      expect(selected, '2027-01-02');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Full slots cannot be selected, narrow screens retain time ranges',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final full = BookingSlot.fromJson(bookingSlotBody(available: false));
      final free = BookingSlot.fromJson({
        ...bookingSlotBody(),
        'startAt': '2026-11-30T13:00:00+07:00',
        'endAt': '2026-11-30T13:30:00+07:00',
      });
      BookingSlot? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: BookingTimes(
                slots: [full, free],
                selected: null,
                onSelected: (slot) => selected = slot,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Buổi sáng'), findsOneWidget);
      expect(find.text('Buổi chiều'), findsOneWidget);
      await tester.tap(find.text('09:00 – 09:30'));
      expect(selected, isNull);
      await tester.tap(find.text('13:00 – 13:30'));
      expect(selected, free);
      expect(tester.takeException(), isNull);
    },
  );
}
