import 'package:flutter/material.dart';

import '../../profile/widgets/patient_avatar.dart';

import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

import 'package:maternal_health_care/features/appointments/widgets/appointment_tile.dart';
import 'package:maternal_health_care/features/queue/widgets/queue_section.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onTab,
    required this.onAppointment,
    required this.onInvoice,
    required this.onNotifications,
  });
  final AppStore store;
  final ValueChanged<int> onTab;
  final ValueChanged<Appointment> onAppointment;
  final VoidCallback onInvoice;
  final VoidCallback onNotifications;
  @override
  Widget build(BuildContext context) {
    final patient = store.patient!;
    final next = store.nextAppointment;
    return AppRefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          store.profile.refresh(),
          store.loadUpcoming(),
          store.refreshQueue(),
          store.billingVm.loadSummary(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Chào bạn,', style: AppText.body),
                    const SizedBox(height: 4),
                    Text(patient.name, style: AppText.pageTitle),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => onTab(4),
                borderRadius: BorderRadius.circular(30),
                child: PatientAvatar(
                  patient: patient,
                  bytes: store.profile.avatarBytes,
                ),
              ),
              const SizedBox(width: 8),
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: onNotifications,
                badge: store.notificationsVm.unreadCount,
              ),
            ],
          ),
          SectionHeading(
            'Lịch khám sắp tới',
            action: 'Xem tất cả',
            onAction: () => onTab(1),
          ),
          if (store.upcomingLoading && next == null)
            const SkeletonList(count: 1)
          else if (store.upcomingError != null)
            ErrorCard(store.upcomingError!, onRetry: store.loadUpcoming)
          else if (next == null)
            const EmptyMessage(
              'Chưa có lịch khám sắp tới',
              'Các lịch hẹn mới sẽ xuất hiện tại đây.',
              icon: Icons.calendar_month_outlined,
            )
          else
            AppointmentTile(next, onTap: () => onAppointment(next)),
          SectionHeading(
            'Hành trình khám',
            action: 'Chi tiết',
            onAction: () => onTab(2),
          ),
          QueueSection(store: store, compact: true, onFollow: () => onTab(2)),
          SectionHeading(
            'Hóa đơn cần thanh toán',
            action: 'Xem tất cả',
            onAction: () => onTab(3),
          ),
          if (store.billingVm.summaryLoading &&
              store.billingVm.outstandingInvoice == null)
            const SkeletonList(count: 1)
          else if (store.billingVm.summaryError != null)
            ErrorCard(
              store.billingVm.summaryError!,
              onRetry: store.billingVm.loadSummary,
            )
          else if (store.billingVm.outstandingInvoice == null)
            const EmptyMessage(
              'Không có hóa đơn cần thanh toán',
              'Các hóa đơn mới sẽ xuất hiện tại đây.',
              icon: Icons.receipt_long_outlined,
            )
          else
            InvoiceTile(
              invoice: InvoicePresentation(
                data: store.billingVm.outstandingInvoice,
              ),
              onTap: onInvoice,
            ),
        ],
      ),
    );
  }
}
