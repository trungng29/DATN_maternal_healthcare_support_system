import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_data.dart';
import '../../../core/widgets/auto_refresh.dart';
import '../../../design.dart';

Future<void> showOverviewSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .75,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );

class FirstVisitSheet extends StatelessWidget {
  const FirstVisitSheet({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Lần đầu đến Tâm An?', style: AppText.section),
      for (final (icon, title, body) in const [
        (
          Icons.calendar_today_outlined,
          '1. Đặt lịch khám',
          'Chọn dịch vụ, bác sĩ hoặc để bệnh viện sắp xếp, rồi xác nhận khung giờ còn trống.',
        ),
        (
          Icons.confirmation_number_outlined,
          '2. Đến quầy tiếp đón',
          'Đến trước giờ hẹn 10–15 phút. Mang theo CCCD/CMND và mở mã hẹn trên ứng dụng.',
        ),
        (
          Icons.description_outlined,
          '3. Xem kết quả',
          'Sau khi khám, mở Lịch khám, chọn lần đã khám và xem kết quả khi bệnh viện cập nhật.',
        ),
      ])
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.cardTitle),
                    const SizedBox(height: 3),
                    Text(body, style: AppText.body),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// A modal covers MainTabs, so keep the visible code in sync with appointment SSE.
class AppointmentCodeSheet extends StatelessWidget {
  const AppointmentCodeSheet({
    super.key,
    required this.store,
    required this.appointmentId,
  });
  final AppStore store;
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final vm = store.appointmentsVm;
    return AutoRefresh(
      changes: store.liveUpdates,
      onRefresh: () => vm.loadUpcoming(background: true),
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final item = vm.upcoming;
          if (vm.upcomingError != null) {
            return ErrorCard(
              'Chưa xác minh được lịch hẹn.',
              onRetry: store.loadUpcoming,
            );
          }
          if (item == null ||
              item.id != appointmentId ||
              !item.status.isScheduled ||
              item.code.trim().isEmpty ||
              store.queue?.appointmentId == appointmentId) {
            return const Text(
              'Lượt hẹn đã thay đổi. Hãy kiểm tra lại trong Lịch khám.',
              style: AppText.body,
            );
          }
          final start = clinicTime(item.startAt);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Mã lịch hẹn', style: AppText.section),
              const SizedBox(height: 10),
              SelectableText(item.code, style: AppText.pageTitle),
              const SizedBox(height: 8),
              Text(item.service, style: AppText.cardTitle),
              Text(
                '${formatTime(start)} · ${formatDate(start)}',
                style: AppText.body,
              ),
              const SizedBox(height: 18),
              AppButton(
                'Sao chép mã hẹn',
                icon: Icons.copy_rounded,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: item.code));
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  showAppMessage(context, 'Đã sao chép mã lịch hẹn.');
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
