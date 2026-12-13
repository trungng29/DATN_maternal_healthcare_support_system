import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/features/notifications/models/notification_destination.dart';
import 'package:maternal_health_care/features/notifications/models/app_notice.dart';
import 'package:maternal_health_care/features/notifications/repositories/notification_repository.dart';
import 'package:maternal_health_care/features/notifications/services/push_service.dart';
import 'package:maternal_health_care/features/notifications/viewmodels/notifications_view_model.dart';
import 'package:maternal_health_care/features/billing/repositories/billing_repository.dart';
import 'package:maternal_health_care/features/billing/viewmodels/billing_view_model.dart';
import 'package:maternal_health_care/features/billing/models/invoice.dart';

import 'support/fake_api.dart';

class FakePushGateway implements PushGateway {
  final messages = StreamController<Map<String, dynamic>>.broadcast();
  final taps = StreamController<Map<String, dynamic>>.broadcast();
  final tokens = StreamController<String>.broadcast();
  bool granted = true;
  Completer<bool>? initializing;
  int shown = 0;
  int cleared = 0;
  int visible = 0;
  Completer<void>? showing;
  Completer<void>? showStarted;
  String currentToken = 'test-device-token-at-least-twenty-chars';
  Map<String, dynamic>? initial;
  @override
  Stream<Map<String, dynamic>> get foreground => messages.stream;
  @override
  Stream<Map<String, dynamic>> get opened => taps.stream;
  @override
  Stream<String> get tokenChanges => tokens.stream;
  @override
  String get platform => 'android';
  @override
  Future<bool> initialize() async =>
      initializing == null ? granted : initializing!.future;
  @override
  Future<bool> permission() async => granted;
  @override
  Future<String?> token() async => currentToken;
  @override
  Future<Map<String, dynamic>?> initialMessage() async => initial;
  @override
  Future<void> show(Map<String, dynamic> data) async {
    showStarted?.complete();
    await showing?.future;
    shown++;
    visible++;
  }

  @override
  Future<void> clear() async {
    cleared++;
    visible = 0;
  }

  @override
  Future<void> dispose() async {
    await messages.close();
    await taps.close();
    await tokens.close();
  }
}

class MemoryInstallation implements InstallationStorage {
  String? id;
  @override
  Future<String?> read() async => id;
  @override
  Future<void> write(String id) async {
    this.id = id;
  }
}

const account = '11111111-1111-4111-8111-111111111111';
const binding = '99999999-9999-4999-8999-999999999999';
Map<String, dynamic> pushData({String user = account, String bind = binding}) =>
    {
      'notificationId': '77777777-7777-4777-8777-777777777777',
      'recipientAccountId': user,
      'bindingId': bind,
      'resourceType': 'appointment',
      'resourceId': '88888888-8888-4888-8888-888888888888',
    };
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('Logout clears a foreground notification whose native display is still pending', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway()
      ..showing = Completer<void>()
      ..showStarted = Completer<void>();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': binding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    gateway.messages.add(pushData());
    await gateway.showStarted!.future;
    final logout = vm.deactivate();
    await settle();
    gateway.showing!.complete();
    await logout;
    await settle();
    expect(gateway.visible, 0);
    expect(gateway.cleared, 1);
  });

  test(
    'Revoked notification permission is detected on resume and can be restored',
    () async {
      final fake = FakeApi();
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      addTearDown(fake.api.close);
      final gateway = FakePushGateway();
      final storage = MemoryInstallation()
        ..id = '22222222-2222-4222-8222-222222222222';
      fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
          reply({'bindingId': binding});
      final vm = PushViewModel(
        NotificationRepository(fake.api),
        gateway: gateway,
        storage: storage,
        enabled: true,
      );
      addTearDown(vm.dispose);
      await vm.activate(account);
      gateway.granted = false;
      await vm.activate(account);
      expect(vm.availability, PushAvailability.denied);
      gateway.messages.add(pushData());
      await settle();
      expect(gateway.shown, 0);
      gateway.granted = true;
      await vm.activate(account);
      expect(vm.availability, PushAvailability.ready);
      gateway.messages.add(pushData());
      await settle();
      expect(gateway.shown, 1);
    },
  );

  test('A push payload without a binding is rejected while registration is pending', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    final started = Completer<void>();
    final release = Completer<void>();
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) async {
      started.complete();
      await release.future;
      return reply({'bindingId': binding});
    };
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    final pending = vm.activate(account);
    await started.future;
    final incomplete = pushData()..remove('bindingId');
    gateway.messages.add(incomplete);
    gateway.taps.add(incomplete);
    await settle();
    final shownBeforeRegistration = gateway.shown;
    final destination = vm.takePending();
    release.complete();
    await pending;
    expect(shownBeforeRegistration, 0);
    expect(destination, isNull);
  });

  test(
    'Logout during push initialization cannot register a stale account',
    () async {
      final fake = FakeApi();
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      addTearDown(fake.api.close);
      final gateway = FakePushGateway()..initializing = Completer<bool>();
      final storage = MemoryInstallation()
        ..id = '22222222-2222-4222-8222-222222222222';
      fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
          reply({'bindingId': binding});
      final vm = PushViewModel(
        NotificationRepository(fake.api),
        gateway: gateway,
        storage: storage,
        enabled: true,
      );
      addTearDown(vm.dispose);
      final activation = vm.activate(account);
      await settle();
      final logout = vm.deactivate();
      gateway.initializing!.complete(true);
      await activation;
      await logout;
      expect(fake.adapter.requests, isEmpty);
      expect(gateway.cleared, 1);
      expect(vm.pendingDestination, isNull);
      await vm.activate(account);
      gateway.messages.add(pushData());
      await settle();
      expect(gateway.shown, 1);
    },
  );

  test('Rejected device binding does not deadlock session cleanup through recursive refresh', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'message': 'Expired'}, 401);
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: FakePushGateway(),
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    fake.api.onSessionEnding = vm.deactivate;
    await vm.activate(account).timeout(const Duration(seconds: 1));
    expect(vm.availability, PushAvailability.unavailable);
    expect(
      fake.adapter.requests.any((request) => request.path == '/auth/refresh'),
      isFalse,
    );
    await fake.api.clearSession().timeout(const Duration(seconds: 1));
    expect(fake.api.session, isNull);
  });

  test('Switching account rebinds the installation and rejects the previous account payload', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    const nextAccount = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    const nextBinding = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
    var currentBinding = binding;
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': currentBinding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    await vm.deactivate();
    final next = sessionBody(
      access: 'access-account-b',
      refresh: 'refresh-account-b',
    );
    (next['user'] as Map<String, dynamic>)['userId'] = nextAccount;
    await fake.api.acceptSession(Session.fromJson(next));
    currentBinding = nextBinding;
    await vm.activate(nextAccount);
    gateway.messages.add(pushData());
    gateway.messages.add(pushData(user: nextAccount, bind: nextBinding));
    await settle();
    expect(gateway.shown, 1);
    expect(
      fake.adapter.requests.last.headers['Authorization'],
      'Bearer access-account-b',
    );
  });

  test('Logout still deletes the provider token when device deactivation fails offline', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (request) =>
        request.method == 'DELETE'
        ? reply({'message': 'Unavailable'}, 503)
        : reply({'bindingId': binding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    await vm.deactivate();
    expect(gateway.cleared, 1);
    expect(vm.error, isNotNull);
    gateway.tokens.add('late-token-event-after-logout');
    await settle();
    expect(
      fake.adapter.requests.where((request) => request.method == 'PUT').length,
      1,
    );
  });

  test(
    'Notification payload only allows known destinations and UUID identifiers',
    () {
      final destination = NotificationDestination.fromData(pushData());
      expect(destination.target, NotificationTarget.appointment);
      expect(destination.resourceId, '88888888-8888-4888-8888-888888888888');
      expect(
        NotificationDestination.fromData({
          'resourceType': 'appointment',
          'resourceId': 'https://evil.test',
        }).target,
        NotificationTarget.inbox,
      );
      expect(
        NotificationDestination.fromData({
          'resourceType': 'consultation',
          'resourceId': destination.resourceId,
        }).target,
        NotificationTarget.inbox,
      );
      expect(
        NotificationDestination.fromData({}).target,
        NotificationTarget.inbox,
      );
    },
  );
  test('Inbox parses nullable readAt and date/time correctly', () {
    final notice = AppNotice.fromJson(noticeBody());
    expect(notice.unread, isTrue);
    expect(notice.createdAt.toUtc(), DateTime.utc(2026, 11, 29, 1));
  });
  test(
    'Read-all synchronizes canonical unread count and readAt from backend',
    () async {
      final fake = FakeApi();
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      addTearDown(fake.api.close);
      var read = false;
      fake.overrides['/api/notifications/in-app'] = (_) => reply({
        'items': [noticeBody(read: read)],
        'page': 1,
        'pageSize': 20,
        'total': 1,
      });
      fake.overrides['/api/notifications/in-app/unread-count'] = (_) =>
          reply({'count': read ? 0 : 1});
      fake.overrides['/api/notifications/in-app/read-all'] = (_) {
        read = true;
        return reply({'updated': 1}, 201);
      };
      final vm = NotificationsViewModel(NotificationRepository(fake.api));
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.unreadCount, 1);
      expect(await vm.markRead(null), isTrue);
      expect(vm.unreadCount, 0);
      expect(vm.items.single.unread, isFalse);
    },
  );
  test(
    'Billing summary traverses all pages without presenting partial totals',
    () async {
      final fake = FakeApi();
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      addTearDown(fake.api.close);
      fake.overrides['/api/billing/invoices'] = (request) =>
          request.queryParameters['cursor'] == null
          ? reply({
              'items': [invoiceBody()],
              'nextPageToken': 'next',
            })
          : reply({
              'items': [
                invoiceBody(
                  id: '99999999-9999-4999-8999-999999999999',
                  balance: 100000,
                ),
              ],
              'nextPageToken': null,
            });
      final vm = BillingViewModel(BillingRepository(fake.api));
      addTearDown(vm.dispose);
      await vm.loadSummary();
      expect(vm.outstandingTotal, 350000);
      expect(vm.unpaidCount, 2);
      expect(
        Invoice.fromJson(invoiceBody(status: 'PAYMENT_PENDING_VERIFICATION'))
            .status,
        InvoiceStatus.pending,
      );
      expect(
        Invoice.fromJson(invoiceBody(status: 'NEW')).status,
        InvoiceStatus.unknown,
      );
    },
  );
  test('Push registers the authenticated user device and does not send userId in the body', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation();
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await storage.write('22222222-2222-4222-8222-222222222222');
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': binding});
    await vm.activate(account);
    expect(vm.availability, PushAvailability.ready);
    final request = fake.adapter.requests.last;
    expect(request.method, 'PUT');
    expect(request.data, {
      'token': gateway.currentToken,
      'platform': 'android',
    });
    expect(request.headers['Authorization'], 'Bearer access-old');
  });
  test(
    'Denied permission registers no token and recovers when permissions change',
    () async {
      final fake = FakeApi();
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      addTearDown(fake.api.close);
      final gateway = FakePushGateway()..granted = false;
      final storage = MemoryInstallation()
        ..id = '22222222-2222-4222-8222-222222222222';
      fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
          reply({'bindingId': binding});
      final vm = PushViewModel(
        NotificationRepository(fake.api),
        gateway: gateway,
        storage: storage,
        enabled: true,
      );
      addTearDown(vm.dispose);
      await vm.activate(account);
      expect(vm.availability, PushAvailability.denied);
      expect(fake.adapter.requests, isEmpty);
      gateway.granted = true;
      await vm.activate(account);
      expect(vm.availability, PushAvailability.ready);
    },
  );
  test('Duplicate foreground messages display once; wrong-account or stale binding never displays', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': binding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    gateway.messages.add(pushData());
    gateway.messages.add(pushData());
    gateway.messages.add(
      pushData(user: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
    );
    gateway.messages.add(
      pushData(bind: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
    );
    await settle();
    expect(gateway.shown, 1);
  });
  test('Token refresh synchronizes and logout revokes the device, clears local notifications, ignores old taps', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': binding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    gateway.tokens.add('rotated-test-token-at-least-twenty-characters');
    await settle();
    expect(fake.adapter.requests.last.data['token'], startsWith('rotated-'));
    await vm.deactivate();
    expect(fake.adapter.requests.last.method, 'DELETE');
    expect(gateway.cleared, 1);
    gateway.taps.add(pushData());
    gateway.messages.add(pushData());
    await settle();
    expect(vm.pendingDestination, isNull);
    expect(gateway.shown, 0);
  });
  test('Cold-start notification is queued until navigation consumes it exactly once', () async {
    final fake = FakeApi();
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    addTearDown(fake.api.close);
    final gateway = FakePushGateway()..initial = pushData();
    final storage = MemoryInstallation()
      ..id = '22222222-2222-4222-8222-222222222222';
    fake.overrides['/api/notifications/devices/${storage.id}'] = (_) =>
        reply({'bindingId': binding});
    final vm = PushViewModel(
      NotificationRepository(fake.api),
      gateway: gateway,
      storage: storage,
      enabled: true,
    );
    addTearDown(vm.dispose);
    await vm.activate(account);
    expect(vm.takePending()?.target, NotificationTarget.appointment);
    expect(vm.takePending(), isNull);
    gateway.taps.add(pushData());
    await settle();
    expect(vm.takePending(), isNull);
  });
}
