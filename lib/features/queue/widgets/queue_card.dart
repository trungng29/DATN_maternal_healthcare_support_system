import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

class QueueCard extends StatelessWidget {
  const QueueCard({
    super.key,
    this.ticket,
    this.footer,
    this.onFollow,
    this.preparing = false,
    this.compact = false,
  });
  final QueueTicket? ticket;
  final Widget? footer;
  final VoidCallback? onFollow;
  final bool preparing;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final current = ticket;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (current != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LƯỢT KHÁM CỦA BẠN',
                    style: TextStyle(
                      color: AppColors.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current.code,
                    style: AppText.pageTitle.copyWith(
                      fontSize: 27,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${current.stageLabel} · ${current.room}',
                    style: AppText.small,
                  ),
                  ...[
                    const SizedBox(height: 10),
                    StatusPill(
                      current.stateLabel,
                      tone: current.state == 'TICKET_STATE_CALLED'
                          ? 'warning'
                          : current.state == 'TICKET_STATE_COMPLETED'
                          ? 'success'
                          : 'info',
                    ),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (current == null) ...[
                  Text(
                    preparing
                        ? 'Đang chuẩn bị lượt khám'
                        : 'Chưa có lượt khám đang hoạt động',
                    style: AppText.cardTitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    preparing ? 'Vé khám sẽ được cập nhật khi được phân công.' : 'Thông tin lượt khám sẽ xuất hiện sau khi bạn được phòng khám tiếp nhận.',
                    style: AppText.small,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22),
                ],
                if (current?.ordinal != null)
                  InfoPair('Số thứ tự', current!.ordinal.toString()),
                if (current?.enqueuedAt != null)
                  InfoPair('Giờ nhận lượt', formatTime(current!.enqueuedAt!)),
                if (current?.calledAt != null)
                  InfoPair('Giờ gọi lượt', formatTime(current!.calledAt!)),
                if (onFollow != null) ...[
                  const SizedBox(height: 15),
                  AppButton(
                    'Theo dõi hàng đợi',
                    secondary: true,
                    onPressed: onFollow,
                  ),
                ],
                if (footer != null) ...[const SizedBox(height: 16), footer!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QueueTimeline extends StatelessWidget {
  const QueueTimeline({super.key, required this.journey, this.appointment});
  final QueueJourney? journey;
  final Appointment? appointment;
  void showHelp(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Theo dõi hàng đợi', style: AppText.pageTitle),
            const SizedBox(height: 12),
            const Text(
              'Trạng thái lượt khám được cập nhật bởi phòng khám. Hãy theo dõi vé và thông báo gọi lượt tại phòng.',
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            AppButton('Đã hiểu', onPressed: () => Navigator.pop(context)),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final current = journey?.activeTicket;
    final state = current?.state;
    final complete =
        journey?.state == 'JOURNEY_STATE_COMPLETED' ||
        appointment?.status == AppointmentStatus.completed;
    final checkedIn =
        journey != null ||
        complete ||
        appointment != null &&
            const {
              AppointmentStatus.checkedIn,
              AppointmentStatus.inClinicalCare,
              AppointmentStatus.completed,
            }.contains(appointment!.status);
    final previous = journey?.displayTicket;
    if (!complete && current == null && previous != null) {
      final message = switch (previous.state) {
        'TICKET_STATE_SKIPPED' => 'Lượt này đã được bỏ qua. Vui lòng liên hệ quầy tiếp nhận để được hỗ trợ.',
        'TICKET_STATE_CANCELLED' =>
          'Số thứ tự này đã bị hủy. Liên hệ quầy tiếp nhận nếu cần hỗ trợ.',
        'TICKET_STATE_COMPLETED' => 'Đã hoàn thành bước này. Thông tin tiếp theo sẽ hiển thị khi phòng khám cập nhật.',
        _ => 'Đang chờ thông tin từ phòng khám.',
      };
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(previous.stageLabel, style: AppText.section),
            const SizedBox(height: 8),
            Text(message, style: AppText.body),
          ],
        ),
      );
    }
    final called = state == 'TICKET_STATE_CALLED';
    final inService = state == 'TICKET_STATE_IN_SERVICE';
    final waiting = state == 'TICKET_STATE_WAITING';
    final hasRoom = current?.room != 'Chưa phân phòng';
    final steps = <(String, String, bool, bool)>[
      (
        'Tiếp nhận',
        checkedIn ? 'Đã tiếp nhận tại phòng khám' : 'Chờ thông tin tiếp nhận',
        checkedIn,
        false,
      ),
      (
        'Đang chờ',
        waiting
            ? hasRoom
                  ? 'Đang chờ tại ${current!.room}'
                  : 'Đang chờ phân phòng'
            : called || inService || complete
            ? 'Đã qua bước chờ'
            : 'Thông tin hàng chờ sẽ được cập nhật',
        called || inService || complete,
        waiting,
      ),
      (
        'Đã được gọi',
        called
            ? hasRoom
                  ? 'Vui lòng đến ${current!.room}'
                  : 'Liên hệ quầy tiếp nhận để biết phòng'
            : inService || complete
            ? 'Đã tiếp nhận lượt khám'
            : 'Theo dõi thông báo gọi lượt',
        inService || complete,
        called,
      ),
      (
        'Đang khám',
        inService
            ? hasRoom
                  ? 'Đang phục vụ tại ${current!.room}'
                  : 'Đang được phục vụ'
            : complete
            ? 'Đã kết thúc khám'
            : 'Chờ thông tin từ phòng khám',
        complete,
        inService,
      ),
      (
        'Hoàn tất',
        complete ? 'Hành trình khám đã kết thúc' : 'Chờ xác nhận hoàn tất',
        complete,
        false,
      ),
    ];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Hành trình lượt khám', style: AppText.section),
              ),
              TextButton(
                onPressed: () => showHelp(context),
                child: const Text('Hướng dẫn'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final step in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 23,
                    height: 23,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: step.$3 || step.$4
                          ? AppColors.blue
                          : AppColors.blueSoft,
                      shape: BoxShape.circle,
                    ),
                    child: step.$3
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : step.$4
                        ? const Icon(Icons.circle, size: 8, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.$1, style: AppText.label),
                        Text(step.$2, style: AppText.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
