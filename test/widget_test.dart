import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';

void main() {
  testWidgets(
    'Login validates email and password then shows the real patient response',
    (tester) async {
      final fake = FakeApi();
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập email hợp lệ.'), findsOneWidget);
      expect(find.text('Mật khẩu cần ít nhất 8 ký tự.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'patient@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Password123!');
      await tester.ensureVisible(find.text('Đăng nhập'));
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Nguyễn Thị An'), findsOneWidget);
      expect(find.text('Hóa đơn'), findsOneWidget);
      expect(find.text('Chưa có lịch khám sắp tới'), findsOneWidget);
      expect(
        fake.adapter.requests.firstWhere((r) => r.path == '/auth/login').data,
        {'email': 'patient@example.com', 'password': 'Password123!'},
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Patient dashboard fits a compact phone and accepts +84 profile phones',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = FakeApi(persisted: true);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Thông tin cá nhân'), 200);
      await tester.tap(find.text('Thông tin cá nhân'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Nguyễn Mai Anh',
      );
      await tester.scrollUntilVisible(
        find.text('Lưu thay đổi'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      final request = fake.adapter.requests.lastWhere((r) => r.method == 'PUT');
      expect(request.data['phoneNumber'], '+84901234567');
      expect(request.data['nationalId'], '012345678901');
      expect(request.data['version'], 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Expired session removes a private detail route from the Navigator',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [appointmentBody()],
        'nextPageToken': null,
      });
      fake.overrides['/api/appointment/appointments/appointment-1'] = (_) =>
          reply({'message': 'Unauthorized'}, 401);
      fake.overrides['/auth/refresh'] = (_) =>
          reply({'message': 'Unauthorized'}, 401);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám thai').first);
      await tester.pumpAndSettle();
      expect(find.text('Chào mừng bạn trở lại'), findsOneWidget);
      expect(find.text('Chi tiết lịch khám'), findsNothing);
      expect(find.byTooltip('Back'), findsNothing);
      expect(fake.storage.value, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Registration calls the real route then opens the profile onboarding form',
    (tester) async {
      final fake = FakeApi();
      fake.overrides['/api/patients/me'] = (_) => reply({
        'error': {'code': 'PATIENT_PROFILE_NOT_FOUND'},
      }, 404);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Đăng ký'));
      await tester.tap(find.text('Đăng ký'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Nguyễn An');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'patient@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'Password123!');
      await tester.ensureVisible(find.text('Tạo tài khoản'));
      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Hoàn thiện hồ sơ'), findsOneWidget);
      expect(
        fake.adapter.requests.any((r) => r.path == '/auth/register'),
        isTrue,
      );
      expect(fake.adapter.requests.any((r) => r.path == '/auth/login'), isTrue);
      expect(find.text('Nguyễn Minh Anh'), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Nguyễn An',
      );
      expect(
        fake.adapter.requests
            .firstWhere((request) => request.path == '/auth/register')
            .data,
        {'email': 'patient@example.com', 'password': 'Password123!'},
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Profile conflicts keep the form and require an explicit reload',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/patients/me'] = (options) => options.method == 'PUT'
          ? reply({
              'error': {'code': 'CONCURRENT_UPDATE'},
            }, 409)
          : reply({'data': patientBody()});
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Thông tin cá nhân'), 200);
      await tester.tap(find.text('Thông tin cá nhân'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Tên Đang Sửa');
      await tester.scrollUntilVisible(
        find.text('Lưu thay đổi'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      expect(find.text('Tải hồ sơ mới'), findsOneWidget);
      expect(find.text('Tên Đang Sửa'), findsOneWidget);
      expect(fake.adapter.requests.where((r) => r.method == 'PUT').length, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
