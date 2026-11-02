import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/flow_screens.dart';
import 'package:maternal_health_care/main.dart';

void main() {
  testWidgets('Login links are blue, bold, and open their forms', (
    tester,
  ) async {
    await tester.pumpWidget(const MaternalHealthCareApp());
    expect(find.text('Sắp ra mắt'), findsNothing);
    expect(find.textContaining('Demo frontend'), findsNothing);
    final loginScroll = find.descendant(
      of: find.byType(LoginScreen),
      matching: find.byType(Scrollable),
    );

    for (final label in ['Quên mật khẩu?', 'Đăng ký']) {
      await tester.scrollUntilVisible(
        find.text(label),
        120,
        scrollable: loginScroll.first,
      );
      final text = tester.widget<Text>(find.text(label));
      expect(text.style?.fontWeight, FontWeight.w800);
      final button = tester.widget<TextButton>(
        find.ancestor(of: find.text(label), matching: find.byType(TextButton)),
      );
      expect(button.style?.foregroundColor?.resolve({}), AppColors.blue);
    }

    await tester.scrollUntilVisible(
      find.text('Quên mật khẩu?'),
      120,
      scrollable: loginScroll.first,
    );
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    expect(find.text('Đặt lại mật khẩu'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Đăng ký'),
      120,
      scrollable: loginScroll.first,
    );
    await tester.tap(find.text('Đăng ký'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo tài khoản'), findsWidgets);
  });

  testWidgets('Demo login validates fields and opens the patient dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(const MaternalHealthCareApp());
    expect(find.text('Chào mừng bạn trở lại'), findsOneWidget);

    await tester.tap(find.text('Đăng nhập'));
    await tester.pump();
    expect(
      find.text('Vui lòng nhập email hoặc số điện thoại.'),
      findsOneWidget,
    );
    expect(find.text('Mật khẩu cần ít nhất 4 ký tự.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'minhanh@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.text('Nguyễn Minh Anh'), findsWidgets);
    expect(find.text('Lịch khám gần nhất'), findsOneWidget);
  });

  testWidgets('Main screens fit a compact 320px phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const MaternalHealthCareApp());
    await tester.enterText(find.byType(TextField).at(0), 'demo');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('Payment simulation updates only local invoice state', () async {
    final store = AppStore();
    final invoice = store.invoices.first;
    expect(store.outstanding, 1250000);
    await store.pay(invoice, 'Chuyển khoản');
    expect(invoice.status, InvoiceStatus.paid);
    expect(invoice.remaining, 0);
    expect(store.outstanding, 0);
    expect(invoice.transactionCode, startsWith('AT-MOCK-'));
    store.dispose();
  });

  testWidgets('Invoice payment flow handles failure, retry, and success', (
    tester,
  ) async {
    final store = AppStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: InvoiceDetailScreen(store: store, invoice: store.invoices.first),
      ),
    );
    await tester.scrollUntilVisible(find.text('Thanh toán ngay'), 200);
    await tester.tap(find.text('Thanh toán ngay'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Mô phỏng kết quả thất bại'),
      200,
    );
    await tester.tap(find.text('Mô phỏng kết quả thất bại'));
    await tester.pumpAndSettle();
    expect(find.text('Thanh toán chưa hoàn tất'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Thử lại'), 200);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Xác nhận thanh toán'), 200);
    await tester.tap(find.text('Xác nhận thanh toán'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Thanh toán thành công'), findsOneWidget);
    expect(store.invoices.first.status, InvoiceStatus.paid);
  });

  testWidgets('Profile edit confirms discard and saves validated changes', (
    tester,
  ) async {
    final store = AppStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => EditProfileScreen(store: store),
                  ),
                ),
                child: const Text('Mở hồ sơ'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở hồ sơ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Nguyễn Mai Anh');
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.text('Mở hồ sơ'), findsOneWidget);
    expect(store.patient.name, 'Nguyễn Minh Anh');

    await tester.tap(find.text('Mở hồ sơ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Nguyễn Mai Anh');
    await tester.scrollUntilVisible(
      find.text('Lưu thay đổi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(store.patient.name, 'Nguyễn Mai Anh');
    expect(find.text('Mở hồ sơ'), findsOneWidget);
  });
}
