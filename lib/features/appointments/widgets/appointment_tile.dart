import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

class AppointmentTile extends StatelessWidget {
  const AppointmentTile(this.item, {super.key, required this.onTap});
  final Appointment item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconTile(Icons.calendar_month_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.service, style: AppText.cardTitle),
                      const SizedBox(height: 4),
                      Text(item.code, style: AppText.small),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '${formatDate(item.startAt)} · ${formatTime(item.startAt)}',
              style: AppText.body,
            ),
            Text(item.doctor, style: AppText.small),
            Text(item.room, style: AppText.small),
            const SizedBox(height: 12),
            StatusPill(item.statusLabel, tone: appointmentTone(item)),
          ],
        ),
      ),
    ),
  );
}
