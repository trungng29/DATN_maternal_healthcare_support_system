import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/queue_widgets.dart';

import 'package:maternal_health_care/features/queue/widgets/queue_section.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({
    super.key,
    required this.store,
    required this.onAppointments,
    required this.onNotifications,
  });
  final AppStore store;
  final VoidCallback onAppointments;
  final VoidCallback onNotifications;
  @override
  Widget build(BuildContext context) {
    final appointment = store.appointments
        .where((item) => item.id == store.queue?.appointmentId)
        .firstOrNull;
    return AppRefreshIndicator(
      onRefresh: store.refreshQueue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
        children: [
          PageHeading(
            'Hàng đợi',
            subtitle: 'Theo dõi vé và công đoạn khám của bạn',
            actions: [
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: onNotifications,
                badge: store.notificationsVm.unreadCount,
              ),
              IconButton(
                tooltip: 'Làm mới hàng đợi',
                onPressed: store.queueLoading ? null : store.refreshQueue,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 11),
          InkWell(
            onTap: onAppointments,
            borderRadius: BorderRadius.circular(18),
            child: Panel(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  const IconTile(Icons.calendar_month_outlined, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Theo dõi theo lịch khám',
                          style: AppText.label,
                        ),
                        Text(
                          appointment == null
                              ? 'Xem các lịch khám của bạn'
                              : '${formatDate(appointment.startAt)} · ${appointment.service}',
                          style: AppText.small,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          QueueSection(store: store),
          const SizedBox(height: 14),
          QueueTimeline(journey: store.queue, appointment: appointment),
          const SizedBox(height: 18),
          const Text(
            'Thông tin tự cập nhật khi bạn đang xem màn hình. Vui lòng chú ý thông báo gọi lượt tại phòng khám.',
            style: AppText.small,
          ),
        ],
      ),
    );
  }
}
