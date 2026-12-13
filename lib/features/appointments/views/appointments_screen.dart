import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

import 'package:maternal_health_care/features/appointments/widgets/appointment_tile.dart';

import 'booking_screen.dart';
import 'appointment_calendar_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({
    super.key,
    required this.store,
    required this.onAppointment,
    required this.onNotifications,
    this.active = true,
  });
  final AppStore store;
  final ValueChanged<Appointment> onAppointment;
  final VoidCallback onNotifications;
  final bool active;
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController controller;
  int section = 0;
  bool bookingVisited = false;
  bool timetable = false;
  bool calendarVisited = false;
  @override
  void initState() {
    super.initState();
    controller = TabController(length: 2, vsync: this);
  }

  void select(int value) {
    setState(() {
      section = value;
      if (value == 1) bookingVisited = true;
    });
    if (controller.index != value) controller.animateTo(value);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: PageHeading(
          'Lịch khám',
          subtitle: 'Theo dõi lịch hẹn và đặt lịch khám',
          actions: [
            IconAction(
              Icons.notifications_none,
              label: 'Mở thông báo',
              onPressed: widget.onNotifications,
              badge: widget.store.notificationsVm.unreadCount,
            ),
          ],
        ),
      ),
      TabBar(
        controller: controller,
        onTap: select,
        labelColor: AppColors.blue,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.blue,
        tabs: const [
          Tab(text: 'Lịch của tôi'),
          Tab(text: 'Đặt lịch khám'),
        ],
      ),
      Expanded(
        child: IndexedStack(
          index: section,
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          icon: Icon(Icons.view_list_outlined),
                          label: Text('Danh sách'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: Icon(Icons.calendar_view_week_outlined),
                          label: Text('Thời khóa biểu'),
                        ),
                      ],
                      selected: {timetable},
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        textStyle: const WidgetStatePropertyAll(
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.blue
                              : AppColors.muted,
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.blueSoft
                              : AppColors.surface,
                        ),
                        padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                      ),
                      onSelectionChanged: (value) => setState(() {
                        timetable = value.single;
                        if (timetable) calendarVisited = true;
                      }),
                    ),
                  ),
                ),
                _AppointmentFilters(store: widget.store),
                Expanded(
                  child: IndexedStack(
                    index: timetable ? 1 : 0,
                    children: [
                      _AppointmentsList(
                        store: widget.store,
                        onAppointment: widget.onAppointment,
                      ),
                      if (calendarVisited)
                        AppointmentCalendarScreen(
                          store: widget.store,
                          status: widget.store.appointmentStatus,
                          active: widget.active && section == 0 && timetable,
                          onAppointment: widget.onAppointment,
                        )
                      else
                        const SizedBox.shrink(),
                    ],
                  ),
                ),
              ],
            ),
            if (bookingVisited)
              BookingScreen(
                store: widget.store,
                active: widget.active && section == 1,
                onAppointment: widget.onAppointment,
                onHistory: () {
                  select(0);
                  widget.store.loadAppointments();
                  widget.store.loadUpcoming();
                },
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    ],
  );
}

class _AppointmentsList extends StatelessWidget {
  const _AppointmentsList({required this.store, required this.onAppointment});
  final AppStore store;
  final ValueChanged<Appointment> onAppointment;
  @override
  Widget build(BuildContext context) => AppRefreshIndicator(
    onRefresh: () async {
      await Future.wait([store.loadAppointments(), store.loadUpcoming()]);
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      children: [
        const SizedBox(height: 16),
        if (store.appointmentsLoading)
          const SkeletonList()
        else ...[
          for (final item in store.appointments)
            AppointmentTile(item, onTap: () => onAppointment(item)),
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

class _AppointmentFilters extends StatelessWidget {
  const _AppointmentFilters({required this.store});
  final AppStore store;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _AppointmentFilterChip(
            label: 'Tất cả',
            selected: store.appointmentStatus == null,
            onSelected: () => store.selectAppointmentStatus(null),
          ),
        ),
        for (final status in AppointmentStatus.values.where(
          (value) => value != AppointmentStatus.unknown,
        ))
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _AppointmentFilterChip(
              label: status.label,
              selected: store.appointmentStatus == status.apiValue,
              onSelected: () => store.selectAppointmentStatus(status.apiValue),
            ),
          ),
      ],
    ),
  );
}

class _AppointmentFilterChip extends StatelessWidget {
  const _AppointmentFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelected(),
    selectedColor: AppColors.blue,
    backgroundColor: AppColors.blueSoft,
    checkmarkColor: Colors.white,
    labelStyle: TextStyle(
      color: selected ? Colors.white : AppColors.blue,
      fontWeight: FontWeight.w600,
    ),
    side: BorderSide(
      color: selected ? AppColors.blue : AppColors.blue.withValues(alpha: .25),
    ),
  );
}
