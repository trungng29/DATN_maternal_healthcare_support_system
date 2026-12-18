import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

class AppointmentActionPlaceholderScreen extends StatefulWidget {
  const AppointmentActionPlaceholderScreen({
    super.key,
    required this.appointment,
    required this.reschedule,
  });
  final Appointment appointment;
  final bool reschedule;
  @override
  State<AppointmentActionPlaceholderScreen> createState() =>
      _AppointmentActionPlaceholderScreenState();
}

class _AppointmentActionPlaceholderScreenState
    extends State<AppointmentActionPlaceholderScreen> {
  DateTime? date;
  TimeOfDay? time;
  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          date ??
          (widget.appointment.startAt.isAfter(now)
              ? widget.appointment.startAt
              : now),
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay.fromDateTime(widget.appointment.startAt),
    );
    if (picked != null && mounted) setState(() => time = picked);
  }

  @override
  Widget build(BuildContext context) => FlowPage(
    title: widget.reschedule ? 'Đổi lịch khám' : 'Hủy lịch khám',
    children: [
      const FeaturePlaceholder(
        'Tính năng tự hủy/đổi lịch đang được hoàn thiện. Bạn có thể xem trước biểu mẫu; vui lòng liên hệ phòng khám để thực hiện yêu cầu.',
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.appointment.code, style: AppText.cardTitle),
            ),
            const Divider(height: 24),
            InfoPair('Dịch vụ', widget.appointment.service),
            InfoPair(
              'Thời gian hiện tại',
              '${formatDate(widget.appointment.startAt)} · ${formatTime(widget.appointment.startAt)}',
            ),
          ],
        ),
      ),
      if (widget.reschedule) ...[
        const SizedBox(height: 18),
        AppButton(
          date == null ? 'Chọn ngày khám mới' : formatDate(date!),
          secondary: true,
          icon: Icons.calendar_month_outlined,
          onPressed: pickDate,
        ),
        const SizedBox(height: 10),
        AppButton(
          time == null ? 'Chọn giờ khám mới' : time!.format(context),
          secondary: true,
          icon: Icons.schedule,
          onPressed: pickTime,
        ),
        const SizedBox(height: 8),
        const Text(
          'Ngày/giờ chọn chỉ là bản nháp, chưa phải slot được phòng khám xác nhận.',
          style: AppText.small,
        ),
      ],
      const SizedBox(height: 18),
      TextField(
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(
          labelText: widget.reschedule ? 'Lý do đổi lịch' : 'Lý do hủy lịch',
        ),
      ),
      const SizedBox(height: 18),
      AppButton(
        widget.reschedule ? 'Xác nhận đổi lịch' : 'Xác nhận hủy',
        danger: !widget.reschedule,
        onPressed: null,
      ),
      const SizedBox(height: 9),
      AppButton(
        widget.reschedule ? 'Giữ lịch hiện tại' : 'Giữ lại',
        secondary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}
