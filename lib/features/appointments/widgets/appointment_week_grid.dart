import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../core/utils/formatters.dart';
import '../models/appointment.dart';
import '../models/appointment_calendar.dart';

const _hourHeight = 100.0;
const _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

class AppointmentWeekGrid extends StatelessWidget {
  const AppointmentWeekGrid({
    super.key,
    required this.items,
    required this.days,
    required this.today,
    required this.horizontal,
    required this.onAppointment,
  });
  final List<Appointment> items;
  final List<DateTime> days;
  final DateTime today;
  final ScrollController horizontal;
  final ValueChanged<Appointment> onAppointment;

  @override
  Widget build(BuildContext context) {
    final entries = [for (final day in days) timetableEntries(items, day)];
    final all = entries.expand((day) => day);
    if (all.isEmpty) return const SizedBox.shrink();
    final dayWidth = math.max(
      164.0,
      all.map((entry) => entry.columns).reduce(math.max) * 84.0,
    );
    final firstHour = all
        .map((item) => (item.startMinute / 60).floor())
        .reduce(math.min);
    final lastHour = math.min(
      24,
      math.max(
        firstHour + 3,
        all.map((item) => (item.endMinute / 60).ceil()).reduce(math.max),
      ),
    );
    final height = (lastHour - firstHour) * _hourHeight;
    return Row(
      key: const ValueKey('appointment-week-grid'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 44,
          child: Column(
            children: [
              const SizedBox(height: 50),
              SizedBox(
                height: height + 20,
                child: Stack(
                  children: [
                    for (var hour = firstHour; hour <= lastHour; hour++)
                      Positioned(
                        top: (hour - firstHour) * _hourHeight,
                        child: Text(
                          '${hour.toString().padLeft(2, '0')}:00',
                          style: AppText.small,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Scrollbar(
            controller: horizontal,
            thumbVisibility: true,
            notificationPredicate: (notification) =>
                notification.metrics.axis == Axis.horizontal,
            child: SingleChildScrollView(
              key: const ValueKey('appointment-week-horizontal'),
              controller: horizontal,
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var day = 0; day < 7; day++)
                    SizedBox(
                      width: dayWidth,
                      child: Column(
                        children: [
                          Container(
                            height: 50,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: days[day] == today
                                  ? AppColors.blueSoft
                                  : AppColors.surface,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              '${_dayLabels[day]} · ${formatDate(days[day])}',
                              style: AppText.label,
                            ),
                          ),
                          Container(
                            height: height + 20,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              border: Border(
                                right: BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: Stack(
                              children: [
                                for (
                                  var hour = firstHour;
                                  hour <= lastHour;
                                  hour++
                                )
                                  Positioned(
                                    top: (hour - firstHour) * _hourHeight,
                                    left: 0,
                                    right: 0,
                                    child: const Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: AppColors.border,
                                    ),
                                  ),
                                for (final entry in entries[day])
                                  Positioned(
                                    top:
                                        (entry.startMinute / 60 - firstHour) *
                                            _hourHeight +
                                        1,
                                    left:
                                        entry.column *
                                            (dayWidth / entry.columns) +
                                        2,
                                    width: dayWidth / entry.columns - 4,
                                    height: math.max(
                                      1,
                                      (entry.endMinute - entry.startMinute) /
                                              60 *
                                              _hourHeight -
                                          2,
                                    ),
                                    child: _TimetableCard(
                                      entry: entry,
                                      onTap: () =>
                                          onAppointment(entry.appointment),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimetableCard extends StatelessWidget {
  const _TimetableCard({required this.entry, required this.onTap});
  final TimetableEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = entry.appointment;
    final textScale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(11) / 11,
    );
    final (surface, foreground) = switch (appointmentTone(item)) {
      'success' => (AppColors.greenSoft, AppColors.green),
      'warning' => (AppColors.orangeSoft, AppColors.orange),
      _ => (AppColors.blueSoft, AppColors.blue),
    };
    final time =
        '${formatTime(hospitalTime(item.startAt))}–${formatTime(hospitalTime(item.endAt))}';
    final label =
        '${item.service}, ${formatDate(hospitalTime(item.startAt))}, $time, ${item.statusLabel}, ${item.doctor}, ${item.room}';
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: BorderSide(color: foreground),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('calendar-entry-${item.id}'),
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, constraints) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                child: constraints.maxHeight < 26 * textScale
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            time,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.small.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (constraints.maxHeight >= 44 * textScale)
                            Text(
                              item.service,
                              maxLines: constraints.maxHeight >= 85 * textScale
                                  ? 2
                                  : 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label,
                            ),
                          if (constraints.maxHeight >= 65 * textScale)
                            Text(
                              item.statusLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.small.copyWith(color: foreground),
                            ),
                          if (constraints.maxHeight >= 115 * textScale)
                            Text(
                              item.doctor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.small,
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
