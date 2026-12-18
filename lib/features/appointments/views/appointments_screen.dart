import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../widgets/appointment_tile.dart';
import 'appointment_calendar_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({
    super.key,
    required this.store,
    required this.active,
    required this.onAppointment,
    required this.onNotifications,
    required this.onBook,
    required this.hasDraft,
  });
  final AppStore store;
  final bool active, hasDraft;
  final VoidCallback onNotifications, onBook;
  final ValueChanged<Appointment> onAppointment;
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  bool week = false, visited = false;
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final current = store.appointmentStatus;
    return Column(
      children: [
        _Header(
          onBook: widget.onBook,
          hasDraft: widget.hasDraft,
          onNotifications: widget.onNotifications,
          unread: store.notificationsVm.unreadCount,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  _mode(false, Icons.format_list_bulleted_rounded, 'Danh sách'),
                  _mode(true, Icons.calendar_view_week_outlined, 'Lịch tuần'),
                ],
              ),
            ),
          ),
        ),
        _StatusFilter(store: store, week: week),
        Expanded(
          child: IndexedStack(
            index: week ? 1 : 0,
            children: [
              _AppointmentsList(
                store: store,
                onAppointment: widget.onAppointment,
              ),
              if (visited)
                AppointmentCalendarScreen(
                  store: store,
                  status: current,
                  active: widget.active && week,
                  onAppointment: widget.onAppointment,
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mode(bool isWeek, IconData icon, String label) {
    final selected = week == isWeek;
    final color = selected ? AppColors.surface : AppColors.brandSlate;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          borderRadius: BorderRadius.circular(13),
          color: selected ? AppColors.blue : AppColors.blueSoft,
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () {
              if (selected) return;
              setState(() {
                week = isWeek;
                visited = true;
              });
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppText.label.copyWith(color: color),
                      ),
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

class _Header extends StatelessWidget {
  const _Header({
    required this.onBook,
    required this.hasDraft,
    required this.onNotifications,
    required this.unread,
  });
  final VoidCallback onBook, onNotifications;
  final bool hasDraft;
  final int unread;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    child: LayoutBuilder(
      builder: (context, size) {
        final label = hasDraft ? 'Tiếp tục đặt lịch' : 'Đặt lịch khám';
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final compact = size.maxWidth < (hasDraft ? 280 : 255) * scale + 68;
        return Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Lịch khám', style: AppText.pageTitle),
                ),
                if (!compact) ...[
                  FilledButton.icon(
                    onPressed: onBook,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      minimumSize: const Size(0, 44),
                    ),
                    icon: Icon(
                      hasDraft
                          ? Icons.edit_calendar_outlined
                          : Icons.add_rounded,
                      size: 19,
                    ),
                    label: Text(
                      label,
                      style: AppText.label.copyWith(color: AppColors.surface),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                IconAction(
                  Icons.notifications_none,
                  label: 'Mở thông báo',
                  onPressed: onNotifications,
                  badge: unread,
                ),
              ],
            ),
            if (compact) ...[
              const SizedBox(height: 12),
              AppButton(
                label,
                icon: hasDraft
                    ? Icons.edit_calendar_outlined
                    : Icons.add_rounded,
                onPressed: onBook,
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.store, required this.week});
  final AppStore store;
  final bool week;
  @override
  Widget build(BuildContext context) {
    final current = store.appointmentStatus;
    final count = store.appointments.length;
    final label = week
        ? 'Trạng thái'
        : store.appointmentsLoading ||
              (count == 0 && store.appointmentsError != null)
        ? 'Lịch hẹn'
        : '$count${store.appointmentCursor == null ? '' : '+'} lịch hẹn';
    final choices = <String, String>{
      'all': 'Tất cả',
      for (final s in AppointmentStatus.values)
        if (s != AppointmentStatus.unknown) s.apiValue: s.label,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 11, 16, 9),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.section)),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<String>(
                tooltip: 'Lọc trạng thái',
                initialValue: current ?? 'all',
                position: PopupMenuPosition.under,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: AppColors.surface,
                onSelected: (value) => store.selectAppointmentStatus(
                  value == 'all' ? null : value,
                ),
                itemBuilder: (_) => [
                  for (final entry in choices.entries)
                    PopupMenuItem(
                      value: entry.key,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(entry.value, style: AppText.body),
                          ),
                          if ((current ?? 'all') == entry.key)
                            const Icon(
                              Icons.check_rounded,
                              color: AppColors.blue,
                              size: 19,
                            ),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Panel(
                    radius: 13,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          size: 17,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            choices[current ?? 'all'] ?? 'Tất cả',
                            style: AppText.label,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: AppColors.brandSlate,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentsList extends StatelessWidget {
  const _AppointmentsList({required this.store, required this.onAppointment});
  final AppStore store;
  final ValueChanged<Appointment> onAppointment;
  @override
  Widget build(BuildContext context) {
    final groups = _groups(store.appointments).toList();
    return AppRefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          store.loadAppointments(),
          store.loadUpcoming(),
          store.refreshQueue(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
        children: [
          if (store.appointmentsLoading)
            const SkeletonList()
          else ...[
            for (final group in groups) ...[
              if (groups.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(group.$1, style: AppText.section),
                ),
              for (final item in group.$2)
                ListenableBuilder(
                  listenable: store.queueVm,
                  builder: (context, _) => AppointmentTile(
                    item,
                    journey: store.queueError == null ? store.queue : null,
                    onTap: () => onAppointment(item),
                  ),
                ),
            ],
            if (store.appointmentsError != null)
              ErrorCard(
                store.appointmentsError!,
                onRetry: () => store.loadAppointments(
                  more:
                      store.appointments.isNotEmpty &&
                      store.appointmentCursor != null,
                ),
              )
            else if (store.appointments.isEmpty)
              const EmptyMessage(
                'Chưa có lịch khám',
                'Không có lịch khám thuộc trạng thái đã chọn.',
                icon: Icons.calendar_month_outlined,
              ),
            if (store.appointmentCursor != null &&
                store.appointmentsError == null) ...[
              const SizedBox(height: 12),
              AppButton(
                'Xem thêm',
                secondary: true,
                loading: store.loadingMore,
                onPressed: () => store.loadAppointments(more: true),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

Iterable<(String, List<Appointment>)> _groups(List<Appointment> items) sync* {
  final groups = <String, List<Appointment>>{
    'Đang khám và chờ khám': [],
    'Hôm nay': [],
    'Sắp tới': [],
    'Đã khám': [],
    'Đã hủy': [],
    'Vắng mặt': [],
    'Lịch khác': [],
  };
  for (final a in items) {
    final key = switch (a.status) {
      AppointmentStatus.checkedIn ||
      AppointmentStatus.inClinicalCare => 'Đang khám và chờ khám',
      AppointmentStatus.booked || AppointmentStatus.reassignmentRequired =>
        isClinicToday(a.startAt)
            ? 'Hôm nay'
            : a.startAt.isBefore(DateTime.now())
            ? 'Lịch khác'
            : 'Sắp tới',
      AppointmentStatus.completed => 'Đã khám',
      AppointmentStatus.cancelled => 'Đã hủy',
      AppointmentStatus.noShow => 'Vắng mặt',
      _ => 'Lịch khác',
    };
    groups[key]!.add(a);
  }
  for (final e in groups.entries) {
    if (e.value.isEmpty) continue;
    e.value.sort(
      (a, b) => e.key == 'Sắp tới' || e.key == 'Hôm nay'
          ? a.startAt.compareTo(b.startAt)
          : b.startAt.compareTo(a.startAt),
    );
    yield (e.key, e.value);
  }
}
