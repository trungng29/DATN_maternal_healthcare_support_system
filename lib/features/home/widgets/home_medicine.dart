import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../../health/services/medication_alarms.dart';
import '../../health/viewmodels/today_schedule.dart';
import 'home_sheets.dart';
import 'overview_cards.dart';

class HomeMedicine extends StatelessWidget {
  const HomeMedicine({
    super.key,
    required this.schedule,
    required this.patientId,
    required this.now,
  });
  final TodaySchedule schedule;
  final String patientId;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final next = schedule.nextAt(now);
    final current = formatTime(clinicTime(now));
    final access = schedule.access;
    final text = switch (access) {
      ReminderAccess.ready => 'Đã bật nhắc trên thiết bị',
      ReminderAccess.imprecise =>
        'Chưa cho phép báo đúng giờ. Chuông có thể trễ.',
      ReminderAccess.blocked => 'Thông báo đang tắt trên thiết bị',
      ReminderAccess.silent => 'Kênh nhắc thuốc đang tắt hoặc im lặng',
      _ => access.label,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (schedule.loadFailed)
          ErrorCard(
            'Chưa cập nhật được lịch thuốc hôm nay.',
            onRetry: () => schedule.reload(patientId),
          ),
        if (schedule.groupsAt(now).isNotEmpty)
          OverviewRow(
            icon: access == ReminderAccess.ready
                ? Icons.alarm_rounded
                : Icons.alarm_off_outlined,
            title: schedule.loadFailed
                ? 'Xem giờ dùng thuốc đã lưu'
                : next == null
                ? 'Đã qua các giờ nhắc hôm nay'
                : next == current
                ? '$next · Đến giờ dùng thuốc'
                : '$next · Giờ tiếp theo',
            subtitle: schedule.loadFailed
                ? 'Chưa xác nhận được lịch mới'
                : text,
            warning: access != ReminderAccess.ready,
            onTap: () =>
                showOverviewSheet(context, _MedicineSheet(schedule, patientId)),
          ),
      ],
    );
  }
}

class _MedicineSheet extends StatefulWidget {
  const _MedicineSheet(this.schedule, this.patientId);
  final TodaySchedule schedule;
  final String patientId;

  @override
  State<_MedicineSheet> createState() => _MedicineSheetState();
}

class _MedicineSheetState extends State<_MedicineSheet> {
  bool busy = false;

  Future<void> _permissions() async {
    final schedule = widget.schedule;
    final enable = schedule.access == ReminderAccess.off;
    setState(() => busy = true);
    try {
      final permission = await schedule.alarms.permissions(request: true);
      if (!mounted || schedule.disposed) return;
      final allowed =
          permission == ReminderAccess.ready ||
          permission == ReminderAccess.imprecise ||
          permission == ReminderAccess.silent;
      await schedule.reload(
        widget.patientId,
        enable: enable && allowed ? true : null,
      );
      if (mounted && enable && !allowed) {
        setState(() => notice = permission.label);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? notice;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.schedule,
    builder: (context, _) {
      final schedule = widget.schedule;
      final access = schedule.access;
      final groups = schedule.groupsAt(DateTime.now());
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Lịch dùng thuốc hôm nay', style: AppText.section),
          const SizedBox(height: 4),
          const Text(
            'Giờ Việt Nam · Theo lịch bạn đã lưu',
            style: AppText.small,
          ),
          const SizedBox(height: 14),
          if (schedule.loadFailed)
            ErrorCard(
              'Chưa cập nhật được lịch thuốc.',
              onRetry: () => schedule.reload(widget.patientId),
            )
          else ...[
            Text(
              access == ReminderAccess.off && notice != null
                  ? notice!
                  : access.label,
              style: AppText.body,
            ),
            if (groups.isNotEmpty &&
                (access == ReminderAccess.off ||
                    access == ReminderAccess.blocked ||
                    access == ReminderAccess.imprecise))
              TextButton.icon(
                icon: const Icon(Icons.notifications_active_outlined),
                onPressed: busy ? null : _permissions,
                label: Text(
                  access == ReminderAccess.off
                      ? 'Bật nhắc trên thiết bị'
                      : 'Kiểm tra quyền nhắc thuốc',
                ),
              ),
            if (access == ReminderAccess.failed)
              TextButton(
                onPressed: () => schedule.reload(widget.patientId),
                child: const Text('Đồng bộ lại'),
              ),
          ],
          if (groups.isEmpty && !schedule.loadFailed)
            const Text('Không có giờ nhắc trong ngày.', style: AppText.body),
          for (final group in groups.entries) ...[
            const Divider(height: 26, color: AppColors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.key, style: AppText.cardTitle),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(group.value.join('\n'), style: AppText.body),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}
