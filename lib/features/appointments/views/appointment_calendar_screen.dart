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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Tuần trước',
                    onPressed: () =>
                        showDay(vm.week.subtract(const Duration(days: 7))),
                    icon: const Icon(Icons.chevron_left, color: AppColors.blue),
                  ),
                  Expanded(
                    child: Text(
                      '${formatDate(days.first)} – ${formatDate(days.last)}',
                      textAlign: TextAlign.center,
                      style: AppText.label,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tuần sau',
                    onPressed: () =>
                        showDay(vm.week.add(const Duration(days: 7))),
                    icon: const Icon(
                      Icons.chevron_right,
                      color: AppColors.blue,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => showDay(today),
                    icon: const Icon(Icons.today_outlined, size: 18),
                    label: const Text('Hôm nay'),
                  ),
                  if (widget.store.nextAppointment case final Appointment next)
                    TextButton.icon(
                      onPressed: () => showDay(hospitalDay(next.startAt)),
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 18,
                      ),
                      label: const Text('Lịch gần nhất'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var index = 0; index < 7; index++)
                    Expanded(
                      child: Semantics(
                        label:
                            '${formatDate(days[index])}, ${vm.items.where((item) => hospitalDay(item.startAt) == days[index]).length} lịch khám',
                        selected: selectedDay == days[index],
                        button: true,
                        child: InkWell(
                          key: ValueKey(
                            'calendar-day-${dateOnly(days[index])}',
                          ),
                          onTap: () => showDay(days[index]),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: selectedDay == days[index]
                                  ? AppColors.blue
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: days[index] == today
                                    ? AppColors.blue
                                    : AppColors.border,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _dayLabels[index],
                                  style: AppText.small.copyWith(
                                    color: selectedDay == days[index]
                                        ? Colors.white
                                        : AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${days[index].day}',
                                  style: AppText.cardTitle.copyWith(
                                    color: selectedDay == days[index]
                                        ? Colors.white
                                        : AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  vm.loaded
                                      ? '${vm.items.where((item) => hospitalDay(item.startAt) == days[index]).length}'
                                      : '–',
                                  style: AppText.small.copyWith(
                                    color: selectedDay == days[index]
                                        ? Colors.white
                                        : AppColors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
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
                  const SizedBox(height: 4),
                  const Text(
                    'Vuốt ngang xem các ngày · Chạm lịch để xem chi tiết',
                    style: AppText.small,
                  ),
                  const SizedBox(height: 12),
                  AppointmentWeekGrid(
                    items: vm.items,
                    days: days,
                    today: today,
                    horizontal: horizontal,
                    onAppointment: widget.onAppointment,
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
