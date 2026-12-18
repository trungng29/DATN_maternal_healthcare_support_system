import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../models/booking.dart';

class BookingProgress extends StatelessWidget {
  const BookingProgress(this.step, {super.key});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Dịch vụ', 'Bác sĩ & giờ', 'Xác nhận'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, label) in labels.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              selected: step == index + 1,
              label: 'Bước ${index + 1} trên 3, $label',
              excludeSemantics: true,
              child: Column(
                children: [
                  Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: index < step ? AppColors.blue : AppColors.border,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (index + 1 < step) ...[
                        const Icon(
                          Icons.check_rounded,
                          color: AppColors.blue,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: AppText.label.copyWith(
                            fontSize: 12,
                            color: index < step
                                ? AppColors.blue
                                : AppColors.brandSlate,
                            fontWeight: index < step
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

IconData serviceIcon(String name) {
  final text = name.toLowerCase();
  if (text.contains('siêu âm')) return Icons.monitor_heart_outlined;
  if (text.contains('xét nghiệm') || text.contains('sàng lọc')) {
    return Icons.science_outlined;
  }
  if (text.contains('sinh mổ')) return Icons.local_hospital_outlined;
  if (text.contains('sinh thường')) return Icons.child_care_rounded;
  if (text.contains('thai')) return Icons.pregnant_woman_rounded;
  if (text.contains('phụ khoa')) return Icons.health_and_safety_outlined;
  return Icons.medical_services_outlined;
}

class BookingServiceTile extends StatelessWidget {
  const BookingServiceTile({
    super.key,
    required this.service,
    required this.selected,
    required this.onTap,
  });
  final BookingService service;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: Panel(
      padding: EdgeInsets.zero,
      borderColor: selected ? AppColors.blue : AppColors.border,
      color: selected ? AppColors.blueSoft : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? AppColors.blue : AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  serviceIcon(service.name),
                  color: selected ? AppColors.surface : AppColors.blue,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            service.name,
                            style: AppText.cardTitle.copyWith(
                              fontSize: 15,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: selected ? AppColors.blue : AppColors.muted,
                        ),
                      ],
                    ),
                    if (service.summary.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        service.summary,
                        style: AppText.small.copyWith(
                          color: AppColors.brandSlate,
                        ),
                        maxLines: selected ? null : 2,
                        overflow: selected
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 14,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (service.baseAmount != null)
                          Text(
                            'Từ ${formatMoney(service.baseAmount!)}',
                            style: AppText.label.copyWith(
                              color: AppColors.blue,
                            ),
                          ),
                        if (service.durationMinutes != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: AppColors.brandSlate,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${service.durationMinutes} phút',
                                  style: AppText.small.copyWith(
                                    fontSize: 12,
                                    color: AppColors.brandSlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class BookingNext extends StatelessWidget {
  const BookingNext(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.brandSlate,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.cardTitle.copyWith(
                color: onPressed == null
                    ? AppColors.brandSlate
                    : AppColors.surface,
              ),
            ),
          ),
          const SizedBox(width: 9),
          const Icon(Icons.arrow_forward_rounded, size: 19),
        ],
      ),
    ),
  );
}

class BookingModePicker extends StatelessWidget {
  const BookingModePicker({
    super.key,
    required this.mode,
    required this.onChanged,
  });
  final BookingMode mode;
  final ValueChanged<BookingMode>? onChanged;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in BookingMode.values) ...[
          if (item != BookingMode.values.first) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              selected: item == mode,
              inMutuallyExclusiveGroup: true,
              child: Panel(
                radius: 16,
                padding: EdgeInsets.zero,
                color: item == mode ? AppColors.blueSoft : AppColors.surface,
                borderColor: item == mode ? AppColors.blue : AppColors.border,
                child: InkWell(
                  onTap: onChanged == null ? null : () => onChanged!(item),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(
                              item == BookingMode.rank
                                  ? Icons.local_hospital_outlined
                                  : Icons.person_search_outlined,
                              color: AppColors.blue,
                              size: 23,
                            ),
                            Icon(
                              item == mode
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_off_rounded,
                              color: item == mode
                                  ? AppColors.blue
                                  : AppColors.muted,
                              size: 19,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item == BookingMode.rank
                              ? 'Bệnh viện sắp xếp'
                              : 'Tự chọn bác sĩ',
                          style: AppText.label.copyWith(
                            color: item == mode
                                ? AppColors.blue
                                : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class BookingDays extends StatelessWidget {
  const BookingDays({
    super.key,
    required this.days,
    required this.selected,
    required this.onChanged,
  });
  final List<DateTime> days;
  final String selected;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final index = days.indexWhere((d) => bookingDate(d) == selected);
    final current = days[index < 0 ? 0 : index];
    final offset = index < 7 ? 0 : 7;
    return Panel(
      padding: const EdgeInsets.fromLTRB(8, 1, 8, 10),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '7 ngày trước',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: offset > 0 && onChanged != null
                    ? () => onChanged!(bookingDate(days[index - 7]))
                    : null,
              ),
              Expanded(
                child: Text(
                  'Tháng ${current.month}, ${current.year}',
                  textAlign: TextAlign.center,
                  style: AppText.cardTitle,
                ),
              ),
              IconButton(
                tooltip: '7 ngày sau',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed:
                    offset == 0 &&
                        index >= 0 &&
                        index + 7 < days.length &&
                        onChanged != null
                    ? () => onChanged!(bookingDate(days[index + 7]))
                    : null,
              ),
            ],
          ),
          Row(
            children: [
              for (final day in days.skip(offset).take(7))
                Expanded(
                  child: Semantics(
                    label: formatDate(day),
                    button: true,
                    selected: day == current,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Material(
                        color: day == current
                            ? AppColors.blue
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: ValueKey('booking-day-${bookingDate(day)}'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: onChanged == null
                              ? null
                              : () => onChanged!(bookingDate(day)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                              horizontal: 1,
                            ),
                            child: Column(
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    weekdays[day.weekday - 1],
                                    style: AppText.small.copyWith(
                                      fontSize: 12,
                                      color: day == current
                                          ? AppColors.surface
                                          : AppColors.brandSlate,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    day.month == current.month
                                        ? '${day.day}'
                                        : '${day.day}/${day.month}',
                                    style: AppText.section.copyWith(
                                      fontSize: scale > 1.3 ? 14 : 16,
                                      color: day == current
                                          ? AppColors.surface
                                          : AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class BookingTimes extends StatelessWidget {
  const BookingTimes({
    super.key,
    required this.slots,
    required this.selected,
    required this.onSelected,
  });
  final List<BookingSlot> slots;
  final BookingSlot? selected;
  final ValueChanged<BookingSlot>? onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
      final cols = ((size.maxWidth + 8) / (113 * scale + 8)).floor().clamp(
        1,
        3,
      );
      final width = (size.maxWidth - 8 * (cols - 1)) / cols;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final morning in [true, false])
            if (slots.any(
              (slot) => (slot.clinicStart.hour < 12) == morning,
            )) ...[
              Row(
                children: [
                  Icon(
                    morning
                        ? Icons.wb_sunny_outlined
                        : Icons.wb_twilight_rounded,
                    size: 17,
                    color: AppColors.brandSlate,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    morning ? 'Buổi sáng' : 'Buổi chiều',
                    style: AppText.small.copyWith(
                      color: AppColors.brandSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in slots.where(
                    (slot) => (slot.clinicStart.hour < 12) == morning,
                  ))
                    SizedBox(width: width, child: _slot(slot)),
                ],
              ),
              const SizedBox(height: 16),
            ],
        ],
      );
    },
  );
  Widget _slot(BookingSlot slot) {
    final active = slot.key == selected?.key;
    final range =
        '${formatTime(slot.clinicStart)} – ${formatTime(slot.clinicEnd)}';
    return Semantics(
      selected: active,
      enabled: slot.available && onSelected != null,
      hint: slot.available ? null : 'Hết chỗ',
      child: OutlinedButton(
        onPressed: slot.available && onSelected != null
            ? () => onSelected!(slot)
            : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: active ? AppColors.blue : AppColors.surface,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: BorderSide(color: active ? AppColors.blue : AppColors.border),
        ),
        child: Text(
          range,
          textAlign: TextAlign.center,
          style: AppText.label.copyWith(
            fontSize: 12,
            decoration: slot.available ? null : TextDecoration.lineThrough,
            color: active
                ? AppColors.surface
                : slot.available
                ? AppColors.ink
                : AppColors.muted,
          ),
        ),
      ),
    );
  }
}
