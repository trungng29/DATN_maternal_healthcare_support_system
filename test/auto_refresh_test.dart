import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/api/repositories.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart';
import 'package:maternal_health_care/core/widgets/auto_refresh.dart';
import 'package:maternal_health_care/features/appointments/viewmodels/appointments_view_model.dart';
import 'package:maternal_health_care/features/billing/repositories/billing_repository.dart';
import 'package:maternal_health_care/features/billing/viewmodels/billing_view_model.dart';
import 'package:maternal_health_care/features/notifications/repositories/live_updates_repository.dart';
import 'package:maternal_health_care/features/notifications/viewmodels/live_updates_view_model.dart';
import 'package:maternal_health_care/features/notifications/repositories/notification_repository.dart';
import 'package:maternal_health_care/features/notifications/viewmodels/notifications_view_model.dart';

import 'support/fake_api.dart';

class FakeLiveRepository extends LiveUpdatesRepository {
  FakeLiveRepository(super.api);
  final connections = <StreamController<void>>[];
  final cancellations = <CancelToken>[];
  @override
  Stream<void> watch(CancelToken cancellation) {
    cancellations.add(cancellation);
    final controller = StreamController<void>.broadcast();
    connections.add(controller);
    return controller.stream;
  }

  Future<void> close() async {
    for (final controller in connections) {
      await controller.close();
    }
  }
}

void main() {
  test('SSE parser accepts fragmented CRLF frames and ignores heartbeats/unknown events', () async {
    const value =
        ': ping\r\n\r\nevent: notification.inbox.changed\r\ndata: {}\r\n\r\n'
        'event: unrelated\ndata: {}\n\nevent: notification.inbox.changed\ndata: {}\n\n';
    final bytes = utf8.encode(value);
    final frames = await LiveUpdatesRepository.inboxChanges(
      Stream.fromIterable([
        bytes.sublist(0, 17),
        bytes.sublist(17, 48),
        bytes.sublist(48),
      ]),
    ).toList();
    expect(frames.length, 2);
  });

  test('SSE uses Bearer auth, refreshes a rejected access token and requests a stream', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    fake.overrides['/auth/refresh'] = (_) =>
        reply(sessionBody(access: 'stream-access'));
    fake.overrides['/api/notifications/in-app/stream'] = (request) {
      if (request.headers['Authorization'] != 'Bearer stream-access') {
        return reply({}, 401);
      }
      expect(request.responseType, ResponseType.stream);
      expect(request.headers['Accept'], 'text/event-stream');
      expect(request.receiveTimeout, Duration.zero);
      return ResponseBody.fromString(
        ': connected\n\nevent: notification.inbox.changed\ndata: {}\n\n',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/event-stream'],
        },
      );
    };
    final events = await LiveUpdatesRepository(fake.api)
        .watch(CancelToken())
        .toList();
    expect(
      events.length,
      2,
    ); // Reconcile on connection, then the invalidation event.
    expect(fake.api.session?.accessToken, 'stream-access');
  });

  testWidgets(
    'Live updates coalesce bursts, reconnect and cancel on background/logout',
    (tester) async {
      final fake = FakeApi();
      final repo = FakeLiveRepository(fake.api);
      final live = LiveUpdatesViewModel(repo);
      var changes = 0;
      live.addListener(() => changes++);
      live.start();
      repo.connections.single.add(null);
      repo.connections.single.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(changes, 1);
      await repo.connections.single.close();
      await tester.pump(const Duration(seconds: 2));
      expect(repo.connections.length, 2);
      repo.connections.last.add(null);
      await tester.pump();
      live.stop();
      await tester.pump(const Duration(seconds: 40));
      expect(changes, 1);
      expect(repo.cancellations.every((token) => token.isCancelled), isTrue);
      expect(repo.connections.length, 2);
      live.dispose();
      await repo.close();
      fake.api.close();
    },
  );

  testWidgets(
    'Visible routes refresh on events and timer, pause in background and refresh on resume',
    (tester) async {
      final changes = ChangeNotifier();
      var requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [appRouteObserver],
          home: AutoRefresh(
            changes: changes,
            onRefresh: () async {
              requests++;
            },
            child: const Scaffold(body: Text('Current')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, 1);
      changes.notifyListeners();
      await tester.pump();
      expect(requests, 2);
      await tester.pump(const Duration(seconds: 15));
      expect(requests, 3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      changes.notifyListeners();
      await tester.pump(const Duration(seconds: 40));
      expect(requests, 3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(requests, 4);
      await tester.pumpWidget(const SizedBox.shrink());
      changes.dispose();
    },
  );

  testWidgets(
    'A covered route stops polling and refreshes immediately after returning',
    (tester) async {
      var requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [appRouteObserver],
          home: AutoRefresh(
            onRefresh: () async {
              requests++;
            },
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('Detail')),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final before = requests;
      await tester.pump(const Duration(seconds: 30));
      expect(requests, before);
      Navigator.of(tester.element(find.text('Detail'))).pop();
      await tester.pumpAndSettle();
      expect(requests, before + 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Events arriving during a refresh produce one follow-up request without overlap',
    (tester) async {
      final changes = ChangeNotifier();
      final release = Completer<void>();
      var requests = 0;
      var concurrent = 0;
      var maximum = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [appRouteObserver],
          home: AutoRefresh(
            changes: changes,
            onRefresh: () async {
              requests++;
              concurrent++;
              if (concurrent > maximum) maximum = concurrent;
              await release.future;
              concurrent--;
            },
            child: const Scaffold(),
          ),
        ),
      );
      await tester.pump();
      changes.notifyListeners();
      changes.notifyListeners();
      await tester.pump();
      expect(requests, 1);
      release.complete();
      await tester.pumpAndSettle();
      expect(requests, 2);
      expect(maximum, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      changes.dispose();
    },
  );

  test('Appointment auto refresh keeps loaded pages/filter and old content until successful', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    var changed = false;
    Completer<void>? waiting;
    fake.overrides['/api/appointment/appointments'] = (request) async {
      expect(request.queryParameters['status'], 'BOOKED');
      await waiting?.future;
      final second = request.queryParameters['cursor'] == 'second';
      return reply({
        'items': [
          appointmentBody(
            id: second ? 'second' : 'first',
            status: changed ? 'COMPLETED' : 'BOOKED',
          ),
        ],
        'nextPageToken': second ? null : 'second',
      });
    };
    final vm = AppointmentsViewModel(AppointmentRepository(fake.api));
    addTearDown(vm.dispose);
    await vm.selectStatus('BOOKED');
    await vm.load(more: true);
    waiting = Completer<void>();
    changed = true;
    final pending = vm.load(background: true);
    expect(vm.items.length, 2);
    expect(vm.loading, isFalse);
    waiting.complete();
    await pending;
    expect(
      vm.items.map((item) => item.status.apiValue),
      everyElement('COMPLETED'),
    );
    expect(vm.items.length, 2);
    expect(vm.status, 'BOOKED');
    fake.overrides['/api/appointment/appointments'] = (_) => reply({}, 503);
    await vm.load(background: true);
    expect(vm.items.length, 2);
    expect(vm.error, isNotNull);
  });

  test('Invoice auto refresh revalidates all loaded pages without loading skeletons', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    var paid = false;
    fake.overrides['/api/billing/invoices'] = (request) {
      final second = request.queryParameters['cursor'] == 'second';
      return reply({
        'items': [
          invoiceBody(
            id: second ? 'second' : 'first',
            status: paid ? 'PAID' : 'OPEN',
            balance: paid ? 0 : 250000,
          ),
        ],
        'nextPageToken': second ? null : 'second',
      });
    };
    final vm = BillingViewModel(BillingRepository(fake.api));
    addTearDown(vm.dispose);
    await vm.load();
    await vm.load(more: true);
    paid = true;
    final pending = vm.load(background: true);
    expect(vm.items.length, 2);
    expect(vm.loading, isFalse);
    await pending;
    expect(vm.items.length, 2);
    expect(vm.items.every((item) => item.balance == 0), isTrue);
  });

  test(
    'Inbox auto refresh retains loaded pages and synchronizes read state',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      var read = false;
      fake.overrides['/api/notifications/in-app'] = (request) {
        final page = request.queryParameters['page'] as int;
        return reply({
          'items': [
            {...noticeBody(read: read), 'id': 'notice-$page'},
          ],
          'page': page,
          'pageSize': 1,
          'total': 2,
        });
      };
      final vm = NotificationsViewModel(NotificationRepository(fake.api));
      addTearDown(vm.dispose);
      await vm.load();
      await vm.load(more: true);
      read = true;
      await vm.load(background: true);
      expect(vm.page, 2);
      expect(vm.items.length, 2);
      expect(vm.items.every((item) => !item.unread), isTrue);
    },
  );

  testWidgets(
    'Appointment tab and periodic refresh show changed server data without a swipe',
    (tester) async {
      final fake = FakeApi(persisted: true);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      var service = 'New appointment';
      fake.overrides['/api/appointment/appointments'] = (_) {
        final data = appointmentBody();
        (data['pricing'] as Map<String, dynamic>)['serviceName'] = service;
        return reply({
          'items': [data],
          'nextPageToken': null,
        });
      };
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Lịch khám'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('New appointment'), findsOneWidget);
      service = 'Updated appointment';
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('Updated appointment'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
