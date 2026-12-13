import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/api/repositories.dart';
import 'package:maternal_health_care/features/notifications/repositories/notification_repository.dart';
import 'package:maternal_health_care/features/notifications/viewmodels/notifications_view_model.dart';

import 'support/fake_api.dart';

Session otherSession() {
  final data = sessionBody(
    access: 'account-b-access',
    refresh: 'account-b-refresh',
  );
  (data['user'] as Map<String, dynamic>)['userId'] =
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  return Session.fromJson(data);
}

void main() {
  test(
    'A login response arriving after logout cannot restore saved credentials',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      final started = Completer<void>();
      final release = Completer<void>();
      fake.overrides['/auth/login'] = (_) async {
        started.complete();
        await release.future;
        return reply(sessionBody());
      };
      final pending = AuthRepository(fake.api)
          .login('patient@example.com', 'password');
      // Attach the error handler before releasing the delayed response.
      final result = pending.then((_) => true, onError: (Object _) => false);
      await started.future;
      await fake.api.logout();
      release.complete();
      expect(await result, isFalse);
      expect(fake.api.session, isNull);
      expect(fake.storage.value, isNull);
    },
  );

  test(
    'A stale auth/me response cannot clear the next account session',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      final started = Completer<void>();
      final release = Completer<void>();
      fake.overrides['/auth/me'] = (_) async {
        started.complete();
        await release.future;
        return reply({'user': authUser()});
      };
      final pending = AuthRepository(fake.api).me();
      final result = pending.then((_) => true, onError: (Object _) => false);
      await started.future;
      await fake.api.acceptSession(otherSession());
      release.complete();
      expect(await result, isFalse);
      expect(fake.api.session?.accessToken, 'account-b-access');
      expect(fake.storage.value, contains('account-b-refresh'));
    },
  );

  test(
    'Session cleanup waiting on a device cannot erase a newer session',
    () async {
      final fake = FakeApi();
      addTearDown(fake.api.close);
      await fake.api.acceptSession(Session.fromJson(sessionBody()));
      final started = Completer<void>();
      final release = Completer<void>();
      fake.api.onSessionEnding = () async {
        started.complete();
        await release.future;
      };
      final clearing = fake.api.clearSession();
      await started.future;
      await fake.api.acceptSession(otherSession());
      release.complete();
      await clearing;
      expect(fake.api.session?.accessToken, 'account-b-access');
      expect(fake.storage.value, contains('account-b-refresh'));
    },
  );

  test('An inbox request finishing after reset does not query the next account unread count', () async {
    final fake = FakeApi();
    addTearDown(fake.api.close);
    await fake.api.acceptSession(Session.fromJson(sessionBody()));
    final started = Completer<void>();
    final release = Completer<void>();
    fake.overrides['/api/notifications/in-app'] = (_) async {
      started.complete();
      await release.future;
      return reply({
        'items': [noticeBody()],
        'page': 1,
        'pageSize': 20,
        'total': 1,
      });
    };
    final vm = NotificationsViewModel(NotificationRepository(fake.api));
    addTearDown(vm.dispose);
    final pending = vm.load();
    await started.future;
    vm.reset();
    await fake.api.acceptSession(otherSession());
    release.complete();
    await pending;
    expect(
      fake.adapter.requests.where((r) => r.path.endsWith('unread-count')),
      isEmpty,
    );
    expect(vm.items, isEmpty);
    expect(vm.loading, isFalse);
  });
}
