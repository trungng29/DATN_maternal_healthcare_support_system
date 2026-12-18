import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../core/widgets/auto_refresh.dart';
import '../../../design.dart';
import '../models/appointment_calendar.dart';
import '../widgets/appointment_week_grid.dart';
import '../viewmodels/appointment_calendar_view_model.dart';

const _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

class AppointmentCalendarScreen extends StatefulWidget {
  const AppointmentCalendarScreen({
    super.key,
    required this.store,
    required this.status,
    required this.active,
    required this.onAppointment,
  });
  final AppStore store;
  final String? status;
  final bool active;
  final ValueChanged<Appointment> onAppointment;
  @override
  State<AppointmentCalendarScreen> createState() =>
      _AppointmentCalendarScreenState();
}

class _AppointmentCalendarScreenState extends State<AppointmentCalendarScreen> {
  late final AppointmentCalendarViewModel vm;
  final horizontal = ScrollController();
  final vertical = ScrollController();
  late DateTime selectedDay;
  bool _scrollPending = true;

  @override
  void initState() {
    super.initState();
    vm = AppointmentCalendarViewModel(widget.store.dependencies.appointments)
      ..status = widget.status
      ..addListener(_scrollToDay);
    selectedDay = hospitalDay(vm.now());
  }

  @override
  void didUpdateWidget(AppointmentCalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status != vm.status) {
      unawaited(vm.selectStatus(widget.status, refresh: widget.active));
    }
  }

  void _scrollToDay() {
    if (!_scrollPending || !vm.loaded) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !horizontal.hasClients || !_scrollPending) return;
      _scrollPending = false;
      final dayWidth =
          (horizontal.position.maxScrollExtent +
              horizontal.position.viewportDimension) /
          7;
      final target = selectedDay.difference(vm.week).inDays * dayWidth;
      horizontal.jumpTo(target.clamp(0, horizontal.position.maxScrollExtent));
    });
  }

  void showDay(DateTime day) {
    setState(() {
      selectedDay = day;
      _scrollPending = true;
    });
    if (vertical.hasClients) vertical.jumpTo(0);
    unawaited(vm.showWeek(day));
    _scrollToDay();
  }

  Widget _weekPicker(List<DateTime> days, DateTime today) {
    final first = days.first, last = days.last;
    final range = first.month == last.month
        ? '${first.day} – ${last.day} tháng ${last.month}, ${last.year}'
        : '${formatDate(first)} – ${formatDate(last)}';
    final counts = <DateTime, int>{};
    for (final item in vm.items) {
      counts.update(hospitalDay(item.startAt), (n) => n + 1, ifAbsent: () => 1);
    }
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Tuần trước',
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.blue,
                ),
                onPressed: () =>
                    showDay(first.subtract(const Duration(days: 7))),
              ),
              Expanded(
                child: Text(
                  range,
                  textAlign: TextAlign.center,
                  style: AppText.cardTitle,
                ),
              ),
              IconButton(
                tooltip: 'Tuần sau',
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.blue,
                ),
                onPressed: () => showDay(first.add(const Duration(days: 7))),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final day in days)
                Expanded(child: _day(day, today, counts[day] ?? 0)),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(
            height: 1,
            color: AppColors.border,
            indent: 6,
            endIndent: 6,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => showDay(today),
                icon: const Icon(Icons.today_outlined, size: 17),
                label: const Text('Hôm nay'),
              ),
              if (widget.store.nextAppointment case final Appointment next)
                TextButton.icon(
                  onPressed: () => showDay(hospitalDay(next.startAt)),
                  icon: const Icon(Icons.event_available_outlined, size: 17),
                  label: const Text('Lịch gần nhất'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _day(DateTime day, DateTime today, int count) {
    final selected = selectedDay == day;
    final isToday = day == today;
    return Semantics(
      label: '${formatDate(day)}, $count lịch khám',
      selected: selected,
      button: true,
      excludeSemantics: true,
      onTap: () => showDay(day),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected
              ? AppColors.blue
              : isToday || count > 0
              ? AppColors.blueSoft
              : AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            key: ValueKey('calendar-day-${dateOnly(day)}'),
            borderRadius: BorderRadius.circular(13),
            onTap: () => showDay(day),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _dayLabels[day.weekday - 1],
                      style: AppText.small.copyWith(
                        fontSize: 12,
                        color: selected
                            ? AppColors.surface
                            : AppColors.brandSlate,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day.day}',
                      style: AppText.section.copyWith(
                        color: selected
                            ? AppColors.surface
                            : isToday
                            ? AppColors.blue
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
    );
  }

  @override
  void dispose() {
    vm.removeListener(_scrollToDay);
    vm.dispose();
    horizontal.dispose();
    vertical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AutoRefresh(
    changes: widget.store.liveUpdates,
    enabled: widget.active,
    onRefresh: () => vm.load(background: true),
    child: AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final today = hospitalDay(vm.now());
        final days = List.generate(
          7,
          (index) => vm.week.add(Duration(days: index)),
        );
        return AppRefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            controller: vertical,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
            children: [
              _weekPicker(days, today),
              const SizedBox(height: 14),
              if (vm.loading)
                const SkeletonList(count: 2)
              else ...[
                if (vm.error != null) ...[
                  ErrorCard(vm.error!, onRetry: vm.load),
                  if (vm.loaded)
                    const Text(
                      'Đang hiển thị dữ liệu lần tải trước.',
                      style: AppText.small,
                    ),
                  const SizedBox(height: 12),
                ],
                if (vm.loaded && vm.items.isEmpty)
                  const EmptyMessage(
                    'Tuần này chưa có lịch khám',
                    'Không có lịch khám thuộc trạng thái đã chọn. Bạn có thể xem tuần khác hoặc đặt lịch mới.',
                    icon: Icons.calendar_view_week_outlined,
                  ),
                if (vm.items.isNotEmpty) ...[
                  Text(
                    '${vm.items.length} lịch khám trong tuần · Giờ Việt Nam (UTC+7)',
                    style: AppText.small,
                  ),
                  const SizedBox(height: 10),
                  Panel(
                    padding: const EdgeInsets.fromLTRB(4, 0, 0, 0),
                    child: AppointmentWeekGrid(
                      items: vm.items,
                      days: days,
                      today: today,
                      horizontal: horizontal,
                      onAppointment: widget.onAppointment,
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    ),
  );
}
