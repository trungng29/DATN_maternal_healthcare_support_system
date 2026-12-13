import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../../../core/widgets/flow_page.dart';
import '../models/notification_destination.dart';
import '../viewmodels/notifications_view_model.dart';
import '../services/push_service.dart';
import '../../../core/widgets/auto_refresh.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.vm,
    required this.onDestination,
    this.push,
    this.updates,
  });
  final NotificationsViewModel vm;
  final ValueChanged<NotificationDestination> onDestination;
  final PushViewModel? push;
  final Listenable? updates;
  @override
  Widget build(BuildContext context) => AutoRefresh(
    changes: updates,
    onRefresh: () => vm.load(background: true),
    child: AnimatedBuilder(
      animation: Listenable.merge([vm, ?push]),
      builder: (context, _) => FlowPage(
        title: 'Thông báo',
        onRefresh: vm.load,
        subtitle: 'Cập nhật mới nhất từ phòng khám',
        actions: [
          IconButton(
            tooltip: 'Làm mới thông báo',
            onPressed: vm.loading ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
        children: [
          if (push?.availability == PushAvailability.denied) ...[
            const Panel(
              child: Text(
                'Thông báo trên thiết bị đang tắt. Bạn vẫn có thể xem cập nhật tại đây.',
                style: AppText.body,
              ),
            ),
            const SizedBox(height: 12),
          ] else if (push?.availability == PushAvailability.unavailable) ...[
            const Panel(
              child: Text(
                'Chưa bật được thông báo trên thiết bị. Vui lòng mở lại ứng dụng để thử lại.',
                style: AppText.body,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: vm.unreadCount == 0 || vm.updating
                  ? null
                  : () => vm.markRead(null),
              child: const Text('Đánh dấu tất cả đã đọc'),
            ),
          ),
          if (vm.error != null) ...[
            ErrorCard(vm.error!, onRetry: vm.load),
            const SizedBox(height: 12),
          ],
          if (vm.loading && vm.items.isEmpty)
            const SkeletonList()
          else if (vm.items.isEmpty && vm.error == null)
            const EmptyMessage(
              'Chưa có thông báo',
              'Thông tin mới từ phòng khám sẽ xuất hiện tại đây.',
              icon: Icons.notifications_none,
            ),
          for (final notice in vm.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: vm.updating
                    ? null
                    : () async {
                        if (notice.unread && !await vm.markRead(notice.id)) {
                          return;
                        }
                        if (!context.mounted) return;
                        onDestination(
                          NotificationDestination.fromData({
                            'resourceType': notice.resourceType,
                            'resourceId': notice.resourceId,
                            'notificationId': notice.id,
                          }),
                        );
                      },
                borderRadius: BorderRadius.circular(18),
                child: Panel(
                  color: notice.unread ? AppColors.blueSoft : Colors.white,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(switch (notice.resourceType) {
                        'queue' => Icons.format_list_numbered_outlined,
                        'appointment' => Icons.calendar_month_outlined,
                        'invoice' => Icons.receipt_long_outlined,
                        _ => Icons.notifications_none,
                      }),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(notice.title, style: AppText.cardTitle),
                            const SizedBox(height: 4),
                            Text(notice.body, style: AppText.small),
                            const SizedBox(height: 6),
                            Text(
                              '${formatDate(notice.createdAt)} · ${formatTime(notice.createdAt)}',
                              style: AppText.small.copyWith(
                                color: AppColors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (notice.unread)
                        const Padding(
                          padding: EdgeInsets.only(left: 7, top: 5),
                          child: Icon(
                            Icons.circle,
                            size: 8,
                            color: AppColors.blue,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (vm.hasMore)
            AppButton(
              'Xem thêm',
              secondary: true,
              loading: vm.loadingMore,
              onPressed: () => vm.load(more: true),
            ),
        ],
      ),
    ),
  );
}
