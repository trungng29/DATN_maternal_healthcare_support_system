import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/features/profile/repositories/patient_repository.dart';
import 'package:maternal_health_care/features/profile/viewmodels/profile_view_model.dart';
import 'package:maternal_health_care/features/profile/widgets/patient_avatar.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';

// Tiny genuine WebP fixtures; no patient image or credentials in tests.
Uint8List photoA() =>
    base64Decode('UklGRh4AAABXRUJQVlA4TBEAAAAvAUAAAAfQpy6Us/+BiOh/AAA=');
Uint8List photoB() =>
    base64Decode('UklGRh4AAABXRUJQVlA4TBEAAAAvAUAAAAdQ2oLUsP+BiOh/AAA=');
ResponseBody imageReply(List<int> bytes) => ResponseBody.fromBytes(
  bytes,
  200,
  headers: {
    Headers.contentTypeHeader: ['image/webp'],
    'cache-control': ['private, no-store'],
  },
);

Future<(FakeApi, ProfileViewModel)> fixture() async {
  final fake = FakeApi();
  await fake.api.acceptSession(Session.fromJson(sessionBody()));
  final vm = ProfileViewModel(PatientRepository(fake.api));
  addTearDown(() {
    vm.dispose();
    fake.api.close();
  });
  return (fake, vm);
}

Future<void> settleAvatar(WidgetTester tester) async {
  final avatars = find.byType(PatientAvatar);
  for (final element in avatars.evaluate()) {
    final bytes = (element.widget as PatientAvatar).bytes;
    if (bytes != null) {
      await tester.runAsync(() => precacheImage(MemoryImage(bytes), element));
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  test('Private avatar uses binary Bearer auth and retains its request mode after 401 refresh', () async {
    final (fake, _) = await fixture();
    fake.overrides['/auth/refresh'] = (_) =>
        reply(sessionBody(access: 'new-token'));
    fake.overrides['/api/patients/me/avatar'] = (request) {
      expect(request.responseType, ResponseType.bytes);
      expect(request.headers['Accept'], 'image/webp,image/*');
      expect(request.queryParameters, isEmpty);
      return request.headers['Authorization'] == 'Bearer new-token'
          ? imageReply(photoA())
          : reply({
              'error': {'code': 'UNAUTHENTICATED'},
            }, 401);
    };
    final bytes = await PatientRepository(fake.api).avatar();
    expect(bytes, photoA());
    expect(
      fake.adapter.requests
          .where((r) => r.path == '/api/patients/me/avatar')
          .length,
      2,
    );
    expect(
      fake.adapter.requests.where((r) => r.path == '/auth/refresh').length,
      1,
    );
  });

  test('No avatar returns null but permission and server failures remain errors with binary JSON envelopes', () async {
    final (fake, _) = await fixture();
    final repository = PatientRepository(fake.api);
    expect(await repository.avatar(), isNull);
    fake.overrides['/api/patients/me/avatar'] = (_) => reply({
      'error': {'code': 'FORBIDDEN', 'requestId': 'test-request'},
    }, 403);
    await expectLater(
      repository.avatar(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 403)
            .having((e) => e.code, 'code', 'FORBIDDEN')
            .having((e) => e.requestId, 'requestId', 'test-request'),
      ),
    );
    fake.overrides['/api/patients/me/avatar'] = (_) => reply({
      'error': {'code': 'SERVICE_UNAVAILABLE'},
    }, 503);
    await expectLater(
      repository.avatar(),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 503)),
    );
    expect(fake.api.session, isNotNull);
  });

  test('Unchanged photos keep memory identity, changed photos replace it, deletion clears it', () async {
    final (fake, vm) = await fixture();
    fake.overrides['/api/patients/me/avatar'] = (_) => imageReply(photoA());
    await vm.loadAvatar();
    final original = vm.avatarBytes;
    await vm.loadAvatar();
    expect(identical(vm.avatarBytes, original), isTrue);
    fake.overrides['/api/patients/me/avatar'] = (_) => imageReply(photoB());
    await vm.loadAvatar();
    expect(vm.avatarBytes, photoB());
    expect(identical(vm.avatarBytes, original), isFalse);
    fake.overrides.remove('/api/patients/me/avatar');
    await vm.loadAvatar();
    expect(vm.avatarBytes, isNull);
    expect(vm.avatarError, isNull);
  });

  test(
    'Image failures keep the last photo and never prevent a profile refresh',
    () async {
      final (fake, vm) = await fixture();
      fake.overrides['/api/patients/me/avatar'] = (_) => imageReply(photoA());
      await vm.loadAvatar();
      final original = vm.avatarBytes;
      fake.overrides['/api/patients/me/avatar'] = (_) => reply({}, 503);
      await vm.refresh();
      expect(vm.patient?.name, patientBody()['fullName']);
      expect(identical(vm.avatarBytes, original), isTrue);
      expect(vm.avatarError, isNotNull);
      expect(vm.refreshError, isNull);
      fake.overrides['/api/patients/me/avatar'] = (_) => imageReply([]);
      await vm.loadAvatar();
      expect(identical(vm.avatarBytes, original), isTrue);
      expect(vm.avatarError, isNotNull);
    },
  );

  test('Logout and a new account discard a late avatar response from the old session', () async {
    final (fake, vm) = await fixture();
    final old = Completer<ResponseBody>();
    final started = Completer<void>();
    fake.overrides['/api/patients/me/avatar'] = (_) {
      started.complete();
      return old.future;
    };
    final pending = vm.loadAvatar();
    await started.future;
    vm.reset();
    await fake.api.clearSession();
    await fake.api.acceptSession(
      Session.fromJson({
        ...sessionBody(access: 'account-b'),
        'user': {
          ...authUser(),
          'userId': '99999999-9999-4999-8999-999999999999',
        },
      }),
    );
    fake.overrides['/api/patients/me/avatar'] = (_) => imageReply(photoB());
    await vm.loadAvatar();
    old.complete(imageReply(photoA()));
    await pending;
    expect(vm.avatarBytes, photoB());
    expect(vm.avatarLoading, isFalse);
    expect(vm.avatarError, isNull);
  });

  testWidgets(
    'A corrupt photo falls back to initials and a replacement photo recovers',
    (tester) async {
      final patient = Patient.fromJson(patientBody());
      await tester.pumpWidget(
        MaterialApp(
          home: PatientAvatar(
            patient: patient,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();
      expect(find.text(patient.initials), findsOneWidget);
      expect(tester.takeException(), isNull);
      final good = photoA();
      await tester.pumpWidget(
        MaterialApp(
          home: PatientAvatar(patient: patient, bytes: good),
        ),
      );
      await settleAvatar(tester);
      expect(find.text(patient.initials), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(home: PatientAvatar(patient: patient, bytes: null)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.text(patient.initials), findsOneWidget);
    },
  );

  testWidgets(
    'Home and profile share the server avatar and a foreground refresh picks up website changes',
    (tester) async {
      final fake = FakeApi(persisted: true);
      var changed = false;
      fake.overrides['/api/patients/me/avatar'] = (_) =>
          imageReply(changed ? photoB() : photoA());
      final store = AppStore(api: fake.api);
      await tester.pumpWidget(MaternalHealthCareApp(store: store));
      await tester.pumpAndSettle();
      await settleAvatar(tester);
      expect(find.byType(PatientAvatar), findsOneWidget);
      expect(
        tester.widget<PatientAvatar>(find.byType(PatientAvatar)).bytes,
        photoA(),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Cá nhân'),
        ),
      );
      await tester.pumpAndSettle();
      await settleAvatar(tester);
      expect(
        tester.widget<PatientAvatar>(find.byType(PatientAvatar)).bytes,
        photoA(),
      );
      changed = true;
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      await settleAvatar(tester);
      expect(
        tester.widget<PatientAvatar>(find.byType(PatientAvatar)).bytes,
        photoB(),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Tổng quan'),
        ),
      );
      await tester.pumpAndSettle();
      await settleAvatar(tester);
      expect(
        tester.widget<PatientAvatar>(find.byType(PatientAvatar)).bytes,
        photoB(),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(store.profile.avatarBytes, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
