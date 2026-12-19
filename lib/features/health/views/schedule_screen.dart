import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/widgets/flow_page.dart';
import '../../../core/viewmodels/view_model.dart';
import '../repositories/health_repository.dart';
import '../services/medication_alarms.dart';
import '../viewmodels/today_schedule.dart';

enum ScheduleResult { saved, removed }

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.repository,
    required this.medicine,
    required this.today,
    required this.patientId,
    this.schedule,
  });
  final HealthRepository repository;
  final Json medicine;
  final TodaySchedule today;
  final String patientId;
  final Json? schedule;
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late DateTime? start = DateTime.tryParse(widget.schedule?['startDate'] ?? ''),
      end = DateTime.tryParse(widget.schedule?['endDate'] ?? '');
  late final times = List<String>.from(widget.schedule?['times'] ?? []);
  int get duration => widget.medicine['durationDays'] as int? ?? 0;
  bool busy = false;
  bool? reminders;
  bool requesting = false;
  ReminderAccess access = ReminderAccess.off;
  @override
  void initState() {
    super.initState();
    loadAccess();
  }

  Future<void> loadAccess() async {
    final alarms = widget.today.alarms;
    final enabled = await alarms.enabled(widget.patientId);
    final current = !alarms.supported
        ? ReminderAccess.unavailable
        : enabled
        ? await alarms.permissions()
        : ReminderAccess.off;
    if (mounted) {
      setState(() {
        reminders = enabled && current != ReminderAccess.blocked;
        access = current;
      });
    }
  }

  Future<void> toggle(bool value) async {
    setState(() => requesting = true);
    final current = value
        ? await widget.today.alarms.permissions(request: true)
        : ReminderAccess.off;
    if (mounted) {
      setState(() {
        access = current;
        reminders =
            value &&
            current != ReminderAccess.blocked &&
            current != ReminderAccess.failed &&
            current != ReminderAccess.unavailable;
        requesting = false;
      });
    }
  }

  Future<void> pickDate(bool first) async {
    final value = await showDatePicker(
      context: context,
      initialDate: first ? start : end ?? start,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (mounted && value != null) {
      setState(() {
        if (first) {
          start = value;
        } else {
          end = value;
        }
      });
    }
  }

  Future<void> addTime() async {
    final value = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (value == null || !mounted) return;
    final time =
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    if (!times.contains(time)) {
      setState(() {
        times.add(time);
        times.sort();
      });
    }
  }

  Future<void> save({bool remove = false}) async {
    if (busy || requesting || reminders == null) return;
    if (remove) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Xóa lịch dùng thuốc?'),
          content: const Text('Đơn thuốc của bác sĩ vẫn được giữ nguyên.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Quay lại'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xóa lịch'),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    } else if (start == null ||
        times.isEmpty ||
        duration <= 0 && (end == null || end!.isBefore(start!))) {
      showAppMessage(
        context,
        'Chọn khoảng ngày hợp lệ và ít nhất một giờ dùng thuốc.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      final preference = remove
          ? await widget.today.alarms.enabled(widget.patientId)
          : reminders;
      if (!mounted) return;
      final item = widget.medicine['id'] as String,
          version = widget.schedule?['version'] as int? ?? 0;
      if (remove) {
        await widget.repository.removeSchedule(item, version);
      } else {
        await widget.repository.schedule(
          item,
          start: start!,
          end: duration > 0 ? null : end,
          times: times,
          version: version,
        );
      }
      if (!mounted) return;
      await widget.today.reload(widget.patientId, enable: preference);
      if (mounted) {
        Navigator.pop(
          context,
          remove ? ScheduleResult.removed : ScheduleResult.saved,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        showAppMessage(context, errorMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: FlowPage(
      title: 'Lịch dùng thuốc',
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.medicine['medicationName'] as String,
                style: AppText.section,
              ),
              Text(
                [
                  widget.medicine['dose'],
                  widget.medicine['frequency'],
                  if (duration > 0) '$duration ngày',
                ].whereType<String>().join(' · '),
                style: AppText.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Chọn ngày và giờ theo đơn của bác sĩ. Lịch hiển thị trên Tổng quan theo giờ Việt Nam (UTC+7).',
          style: AppText.body,
        ),
        for (final first in [true, if (duration <= 0) false])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(first ? 'Ngày bắt đầu' : 'Ngày kết thúc'),
            subtitle: Text(
              (first ? start : end) == null
                  ? 'Chọn ngày'
                  : formatDate((first ? start : end)!),
            ),
            onTap: busy ? null : () => pickDate(first),
          ),
        Wrap(
          spacing: 6,
          children: [
            for (final time in times)
              InputChip(
                label: Text(time),
                onDeleted: busy
                    ? null
                    : () => setState(() => times.remove(time)),
              ),
            if (times.length < 12)
              ActionChip(
                avatar: const Icon(Icons.add),
                label: const Text('Thêm giờ'),
                onPressed: busy ? null : addTime,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.today.alarms.supported) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Nhắc thuốc trên thiết bị này',
              style: AppText.cardTitle,
            ),
            subtitle: Text(access.label, style: AppText.small),
            value: reminders == true,
            onChanged: reminders == null || busy || requesting ? null : toggle,
          ),
          if (access == ReminderAccess.imprecise)
            TextButton(
              onPressed: busy || requesting ? null : () => toggle(true),
              child: const Text('Cho phép báo thức chính xác'),
            ),
          const Text(
            'Áp dụng cho tất cả lịch thuốc của bạn khi lưu. Thông báo không hiển thị tên thuốc.',
            style: AppText.small,
          ),
        ] else
          Text(access.label, style: AppText.small),
        const SizedBox(height: 20),
        AppButton(
          'Lưu lịch dùng thuốc',
          onPressed: requesting || reminders == null ? null : () => save(),
          loading: busy,
        ),
        if (widget.schedule != null)
          TextButton(
            onPressed: busy || requesting ? null : () => save(remove: true),
            child: const Text('Xóa lịch dùng thuốc'),
          ),
      ],
    ),
  );
}
