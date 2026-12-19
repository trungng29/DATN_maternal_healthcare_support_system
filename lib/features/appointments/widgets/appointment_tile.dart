import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

class AppointmentTile extends StatelessWidget {
  const AppointmentTile(
    this.item, {
    super.key,
    required this.onTap,
    this.journey,
  });
  final Appointment item;
  final QueueJourney? journey;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final start = clinicTime(item.startAt);
    final end = clinicTime(item.endAt);
    final reassign = item.status == AppointmentStatus.reassignmentRequired;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        radius: 20,
        padding: EdgeInsets.zero,
        shadow: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _CalendarDate(start),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusPill(
                            item.statusLabel,
                            tone: appointmentTone(item),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            item.service,
                            style: AppText.section.copyWith(fontSize: 17),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                color: AppColors.blue,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${formatTime(start)} – ${formatTime(end)}',
                                  style: AppText.label.copyWith(
                                    color: AppColors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _line(
                  Icons.medical_services_outlined,
                  reassign
                      ? 'Đang phân công lại bác sĩ'
                      : item.doctorId == null && item.status.isScheduled
                      ? 'Đang chờ phân công'
                      : item.doctor,
                ),
                if (!reassign &&
                    (item.room != 'Chưa phân phòng' ||
                        item.status.isScheduled)) ...[
                  const SizedBox(height: 8),
                  _line(Icons.meeting_room_outlined, item.room),
                ],
                if (journey?.appointmentId == item.id &&
                    (item.status == AppointmentStatus.checkedIn ||
                        item.status == AppointmentStatus.inClinicalCare)) ...[
                  const SizedBox(height: 14),
                  _QueueSummary(journey!),
                ],
                const Divider(height: 26, color: AppColors.border),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.code,
                        style: AppText.small.copyWith(
                          fontSize: 12,
                          color: AppColors.brandSlate,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Chi tiết',
                      style: AppText.label.copyWith(color: AppColors.blue),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColors.blue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String value) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.blue),
      const SizedBox(width: 10),
      Expanded(child: Text(value, style: AppText.body.copyWith(height: 1.38))),
    ],
  );
}

class _QueueSummary extends StatelessWidget {
  const _QueueSummary(this.journey);
  final QueueJourney journey;

  @override
  Widget build(BuildContext context) {
    final ticket = journey.displayTicket;
    final called = ticket?.state == 'TICKET_STATE_CALLED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: called ? AppColors.orangeSoft : AppColors.blueSoft,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(
            called
                ? Icons.campaign_outlined
                : Icons.confirmation_number_outlined,
            color: called ? AppColors.orange : AppColors.blue,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket == null
                      ? 'Đang chờ cấp số'
                      : '${ticket.code} · ${ticket.stateLabel}',
                  style: AppText.label,
                ),
                if (ticket != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${ticket.stageLabel} · ${ticket.room}',
                    style: AppText.small.copyWith(color: AppColors.brandSlate),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarDate extends StatelessWidget {
  const _CalendarDate(this.date);
  final DateTime date;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return Semantics(
      label: formatDate(date),
      excludeSemantics: true,
      child: Container(
        width: (70 * scale).clamp(70, 88),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.blue,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Tháng ${date.month}',
                  style: AppText.label.copyWith(
                    color: AppColors.surface,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              date.day.toString().padLeft(2, '0'),
              style: AppText.pageTitle.copyWith(
                color: AppColors.blue,
                fontSize: 26,
                height: 1.15,
              ),
            ),
            Text(
              '${date.year}',
              style: AppText.small.copyWith(
                color: AppColors.brandSlate,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }
}
