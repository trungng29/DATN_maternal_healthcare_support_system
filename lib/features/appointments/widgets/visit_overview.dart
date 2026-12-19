import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design.dart';
import '../../../models.dart';

class VisitOverview extends StatelessWidget {
  const VisitOverview({
    super.key,
    required this.appointment,
    required this.patient,
  });
  final Appointment appointment;
  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final start = clinicTime(a.startAt), end = clinicTime(a.endAt);
    final assigning = a.status == AppointmentStatus.reassignmentRequired;
    final channel = switch (a.channel) {
      'ONLINE' => 'Trực tuyến',
      'RECEPTION' || 'WALK_IN' => 'Tại quầy tiếp đón',
      _ => null,
    };
    final selection = switch (a.selectionMode) {
      'RANK' => 'Bệnh viện sắp xếp',
      'DOCTOR' => 'Chọn bác sĩ',
      _ => null,
    };
    final booking = [channel, selection].whereType<String>().join(' · ');
    final code = a.roomCode?.trim() ?? '';
    final number = code.replaceAll(RegExp(r'\D'), '');
    final showCode =
        code.isNotEmpty &&
        !a.room.toLowerCase().contains(code.toLowerCase()) &&
        (number.isEmpty || !a.room.contains(number));
    final room = showCode ? '$code · ${a.room}' : a.room;
    final doctor = assigning
        ? 'Đang phân công lại bác sĩ'
        : a.doctorId == null
        ? 'Đang chờ phân công'
        : a.doctor;
    final color = switch (a.status) {
      AppointmentStatus.completed => AppColors.greenSoft,
      AppointmentStatus.cancelled ||
      AppointmentStatus.noShow => AppColors.orangeSoft,
      _ => AppColors.blueSoft,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          color: AppColors.blue,
          borderColor: AppColors.blue,
          radius: 22,
          padding: const EdgeInsets.fromLTRB(18, 17, 15, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      a.status == AppointmentStatus.completed
                          ? Icons.check_circle_outline_rounded
                          : a.status.isScheduled
                          ? Icons.event_available_rounded
                          : Icons.info_outline,
                      size: 15,
                      color: AppColors.ink,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        a.statusLabel,
                        style: AppText.label.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              Text(
                a.service,
                style: AppText.pageTitle.copyWith(color: AppColors.surface),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  _when(Icons.calendar_today_outlined, formatDate(start)),
                  _when(
                    Icons.access_time_rounded,
                    '${formatTime(start)} – ${formatTime(end)}',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: AppColors.surface.withValues(alpha: .24),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mã hẹn  ${a.code}',
                      style: AppText.small.copyWith(
                        color: AppColors.surface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sao chép mã hẹn',
                    color: AppColors.surface,
                    iconSize: 18,
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: a.code));
                      if (context.mounted) {
                        showAppMessage(context, 'Đã sao chép mã lịch hẹn.');
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
          child: Column(
            children: [
              _row(Icons.person_outline_rounded, 'Người khám', patient.name),
              _row(
                Icons.medical_services_outlined,
                'Bác sĩ',
                doctor,
                subtitle: assigning ? null : a.specialty,
                divider: true,
              ),
              if (!assigning &&
                  (a.room != 'Chưa phân phòng' || a.status.isScheduled))
                _row(
                  Icons.meeting_room_outlined,
                  'Phòng khám',
                  room,
                  divider: true,
                ),
              if (a.reasonForVisit?.isNotEmpty == true)
                _row(
                  Icons.edit_note_outlined,
                  'Lý do đặt khám',
                  a.reasonForVisit!,
                  divider: true,
                ),
              if (a.cancellationReason?.trim().isNotEmpty == true)
                _row(
                  Icons.event_busy_outlined,
                  'Lý do hủy',
                  a.cancellationReason!,
                  divider: true,
                ),
              if (booking.isNotEmpty)
                _row(
                  Icons.event_note_outlined,
                  'Hình thức đặt lịch',
                  booking,
                  divider: true,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _when(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: AppColors.surface, size: 17),
      const SizedBox(width: 7),
      Flexible(
        child: Text(
          text,
          style: AppText.label.copyWith(color: AppColors.surface),
        ),
      ),
    ],
  );

  Widget _row(
    IconData icon,
    String label,
    String value, {
    bool divider = false,
    String? subtitle,
  }) => Column(
    children: [
      if (divider)
        const Divider(indent: 48, height: 1, color: AppColors.border),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            IconTile(icon, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppText.small.copyWith(
                      fontSize: 12,
                      color: AppColors.brandSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(value, style: AppText.cardTitle),
                  if (subtitle?.isNotEmpty == true)
                    Text(
                      subtitle!,
                      style: AppText.small.copyWith(
                        color: AppColors.brandSlate,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class VisitTimeline extends StatelessWidget {
  const VisitTimeline({super.key, required this.appointment});
  final Appointment appointment;
  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final steps = [
      if (a.createdAt != null) ('Đặt lịch', a.createdAt!),
      if (a.checkedInAt != null) ('Tiếp nhận', a.checkedInAt!),
      if (a.clinicalStartedAt != null) ('Bắt đầu khám', a.clinicalStartedAt!),
      if (a.completedAt != null) ('Hoàn thành', a.completedAt!),
      if (a.cancelledAt != null) ('Hủy lịch', a.cancelledAt!),
    ];
    if (steps.isEmpty && a.rescheduleCount == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Các mốc của lịch hẹn'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, step) in steps.indexed) ...[
                if (index > 0)
                  const Divider(height: 22, color: AppColors.border),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 17,
                      color: AppColors.blue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(step.$1, style: AppText.label)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${formatTime(clinicTime(step.$2))} · ${formatDate(clinicTime(step.$2))}',
                        textAlign: TextAlign.end,
                        style: AppText.small.copyWith(
                          color: AppColors.brandSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (a.rescheduleCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Đã đổi lịch ${a.rescheduleCount} lần',
                    style: AppText.small,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
