import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart';
import 'package:maternal_health_care/features/billing/viewmodels/billing_view_model.dart';
import 'package:maternal_health_care/placeholder_screens.dart';
import 'package:maternal_health_care/queue_widgets.dart';

import 'support/fake_api.dart';

Future<void> reveal(WidgetTester tester, Finder target) async {
  final scrollable = find
      .descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(target, 150, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Profile has no billing history and isolated payment previews stay read-only',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = FakeApi(persisted: true);
      final store = AppStore(api: fake.api);
      await tester.pumpWidget(MaternalHealthCareApp(store: store));
      await tester.pumpAndSettle();
      expect(find.byType(QueueCard), findsNothing);
      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Đổi mật khẩu'));
      expect(find.text('Lịch sử hóa đơn'), findsNothing);
      expect(
        fake.adapter.requests.where((r) => r.path.contains('/billing/')),
        isEmpty,
      );

      // The payment preview is no longer reachable from any patient tab.
      Navigator.of(tester.element(find.byType(NavigationBar))).push<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/invoice-preview'),
          builder: (_) => InvoiceDetailScreen(
            vm: InvoiceDetailViewModel(
              store.dependencies.billing,
              invoiceBody()['id'] as String,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      await reveal(tester, find.text('Xem phương thức thanh toán'));
      await tester.tap(find.text('Xem phương thức thanh toán'));
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(
        ElevatedButton,
        'Xác nhận thanh toán',
      );
      await reveal(tester, confirm);
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
      await reveal(tester, find.text('Xem trước kết quả'));
      await tester.tap(find.text('Xem trước kết quả'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Xem trước thành công'));
      await tester.tap(find.text('Xem trước thành công'));
      await tester.pumpAndSettle();
      expect(find.text('Thanh toán thành công · xem trước'), findsOneWidget);
      expect(
        fake.adapter.requests.any(
          (request) =>
              request.method != 'GET' &&
              (request.path.contains('/billing/') ||
                  request.path.contains('/payment-callbacks/')),
        ),
        isFalse,
      );
      expect(store.phase, SessionPhase.ready);
      expect(store.patient!.name, 'Nguyễn Thị An');
      expect(tester.takeException(), isNull);
      await reveal(tester, find.text('Về hóa đơn'));
      await tester.tap(find.text('Về hóa đơn'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Notification inbox shows real data and enables read-all when unread exists',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/notifications/in-app'] = (_) => reply({
        'items': [noticeBody(read: true)],
        'page': 1,
        'pageSize': 20,
        'total': 1,
      });
      await tester.pumpWidget(
        MaternalHealthCareApp(store: AppStore(api: fake.api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mở thông báo'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      final markRead = find.widgetWithText(
        TextButton,
        'Đánh dấu tất cả đã đọc',
      );
      expect(tester.widget<TextButton>(markRead).onPressed, isNull);
      await reveal(tester, find.text('Nhắc lịch khám'));
      await tester.tap(find.text('Nhắc lịch khám'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết lịch khám'), findsOneWidget);
      expect(
        fake.adapter.requests.any(
          (request) => request.path == '/api/notifications/in-app',
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Cancel and reschedule drafts keep the real appointment unchanged',
    (tester) async {
      final fake = FakeApi(persisted: true);
      fake.overrides['/api/appointment/appointments'] = (_) => reply({
        'items': [appointmentBody()],
        'nextPageToken': null,
      });
      fake.overrides['/api/appointment/appointments/appointment-1'] = (_) =>
          reply(appointmentBody());
      final store = AppStore(api: fake.api);
      await tester.pumpWidget(MaternalHealthCareApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chi tiết lịch khám'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Hủy lịch khám'));
      await tester.tap(find.text('Hủy lịch khám'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Nội dung nháp');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      final cancel = find.widgetWithText(ElevatedButton, 'Xác nhận hủy');
      await reveal(tester, cancel);
      expect(tester.widget<ElevatedButton>(cancel).onPressed, isNull);
      await reveal(tester, find.text('Giữ lại'));
      await tester.tap(find.text('Giữ lại'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Đổi lịch khám'));
      await tester.tap(find.text('Đổi lịch khám'));
      await tester.pumpAndSettle();
      final reschedule = find.widgetWithText(
        ElevatedButton,
        'Xác nhận đổi lịch',
      );
      await reveal(tester, reschedule);
      expect(tester.widget<ElevatedButton>(reschedule).onPressed, isNull);
      expect(store.appointments.single.status, AppointmentStatus.booked);
      expect(
        store.appointments.single.startAt.toUtc(),
        DateTime.utc(2026, 11, 8, 1),
      );
      expect(
        fake.adapter.requests.any(
          (request) =>
              request.method != 'GET' &&
              request.path.startsWith('/api/appointment/'),
        ),
        isFalse,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
