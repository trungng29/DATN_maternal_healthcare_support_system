import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart';

import 'support/fake_api.dart';

void main() {
  testWidgets('Login keeps the complete navbar logo on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaternalHealthCareApp(store: AppStore(api: FakeApi().api)),
    );
    await tester.pumpAndSettle();

    final symbol = find.image(
      const AssetImage('assets/brand/logo-symbol-ui.png'),
    );
    final slogan = find.text('Trọn vẹn yêu thương, vẹn toàn yên tâm');
    expect(symbol, findsOneWidget);
    expect(find.text('TÂM AN'), findsOneWidget);
    expect(find.text('HOSPITAL'), findsOneWidget);
    expect(slogan, findsOneWidget);
    expect(tester.getTopLeft(symbol).dx, greaterThanOrEqualTo(0));
    expect(tester.getBottomRight(slogan).dx, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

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
      expect(find.text('Chào Nguyễn Thị An'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(3));
      expect(find.text('Hóa đơn'), findsNothing);
      expect(find.text('Hàng đợi'), findsNothing);
      expect(find.text('Đặt lịch khám'), findsOneWidget);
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
      await tester.scrollUntilVisible(find.text('012345678901'), 130);
      expect(find.text('********8901'), findsNothing);
      expect(find.text('0901 234 567'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Chỉnh sửa'), 200);
      await tester.tap(find.text('Chỉnh sửa'));
      await tester.pumpAndSettle();
      expect(find.text('0901234567'), findsOneWidget);
      expect(find.text('+84901234567'), findsNothing);
      expect(find.text('012345678901'), findsOneWidget);
      expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .singleWhere((w) => w.controller.text == '012345678901')
            .obscureText,
        isFalse,
      );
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
    'The full ID and local phone remain editable with large text and the keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetViewInsets);
      final fake = FakeApi(persisted: true);
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Chỉnh sửa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chỉnh sửa'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(5));
      final id = fields.at(2), phone = fields.at(3);
      await tester.enterText(id, '123');
      await tester.enterText(phone, '1234');
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      await tester.pumpAndSettle();
      expect(find.text('Lưu thay đổi').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      expect(find.text('Số điện thoại không hợp lệ.'), findsOneWidget);
      expect(find.text('CCCD/CMND cần 9 hoặc 12 chữ số.'), findsOneWidget);
      expect(fake.adapter.requests.where((r) => r.method == 'PUT'), isEmpty);
      await tester.enterText(id, '001234567890');
      await tester.enterText(phone, '0987 654 321');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      final saved = fake.adapter.requests.singleWhere((r) => r.method == 'PUT');
      expect(saved.data['phoneNumber'], '+84987654321');
      expect(saved.data['nationalId'], '001234567890');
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
      await tester.tap(find.text('Chi tiết lịch khám'));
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
      await tester.scrollUntilVisible(find.text('Chỉnh sửa'), 200);
      await tester.tap(find.text('Chỉnh sửa'));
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
      await tester.scrollUntilVisible(
        find.text('Tên Đang Sửa'),
        -150,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Tên Đang Sửa'), findsOneWidget);
      expect(fake.adapter.requests.where((r) => r.method == 'PUT').length, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
