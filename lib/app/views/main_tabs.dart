import 'dart:async';

import '../../features/appointments/views/booking_screen.dart';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

import 'package:maternal_health_care/flow_screens.dart';
import 'package:maternal_health_care/tab_screens.dart';

import '../../features/notifications/models/notification_destination.dart';
import '../../core/widgets/auto_refresh.dart';

class MainTabs extends StatefulWidget {
  const MainTabs({super.key, required this.store});
  final AppStore store;
  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> with WidgetsBindingObserver {
  PatientTab tab = PatientTab.home;
  int calendarKey = 0;
  late BookingDraft draft = BookingDraft(widget.store);
  bool get hasDraft => draft.vm.service != null && draft.vm.created == null;
  bool foreground = true;
  StreamSubscription<NotificationDestination>? _pushTaps;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _pushTaps = widget.store.push.destinations.listen((_) => _consumePush());
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePush());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) _consumePush();
  }

  @override
  void dispose() {
    draft.dispose();
    unawaited(_pushTaps?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void changeTab(PatientTab index) {
    setState(() => tab = index);
  }

  void openCalendar({String? status}) {
    if (widget.store.appointmentStatus != status) {
      widget.store.selectAppointmentStatus(status);
    }
    calendarKey++;
    changeTab(PatientTab.appointments);
  }

  Future<void> openBooking() async {
    if (draft.vm.created != null) {
      draft.dispose();
      draft = BookingDraft(widget.store);
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (bookingContext) => BookingScreen(
          store: widget.store,
          active: true,
          draft: draft,
          onAppointment: openAppointment,
          onHistory: () {
            Navigator.pop(bookingContext);
            openCalendar();
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void openQueue([String? id]) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => QueueScreen(store: widget.store, resourceId: id),
    ),
  );
  void openAppointment(Appointment item) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          AppointmentDetailScreen(store: widget.store, appointment: item),
    ),
  );
  Future<void> openInvoiceVisit(String id) async {
    final owner = widget.store.patient?.id;
    if (owner == null) return;
    try {
      final invoice = await widget.store.dependencies.billing.detail(id);
      if (!mounted || widget.store.patient?.id != owner) return;
      final visitId = invoice.appointmentId;
      if (invoice.id == id &&
          invoice.patientId == owner &&
          visitId != null &&
          visitId.isNotEmpty) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentDetailScreen(
              store: widget.store,
              appointmentId: visitId,
            ),
          ),
        );
        return;
      }
      showAppMessage(context, 'Thông báo này không gắn với lịch khám nào.');
    } catch (_) {
      if (mounted) {
        showAppMessage(context, 'Chưa mở được lịch khám. Vui lòng thử lại.');
      }
    }
  }

  void openNotifications() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => NotificationsScreen(
        updates: widget.store.liveUpdates,
        vm: widget.store.notificationsVm,
        push: widget.store.push,
        onDestination: _openDestination,
      ),
    ),
  );
  void _consumePush() {
    if (!mounted || !foreground || widget.store.phase != SessionPhase.ready) {
      return;
    }
    final destination = widget.store.push.takePending();
    if (destination == null ||
        destination.recipientAccountId != widget.store.user?.id) {
      return;
    }
    if (destination.notificationId != null) {
      unawaited(
        widget.store.notificationsVm.markRead(destination.notificationId),
      );
    }
    _openDestination(destination);
  }

  void _openDestination(NotificationDestination destination) {
    if (!mounted || widget.store.phase != SessionPhase.ready) return;
    switch (destination.target) {
      case NotificationTarget.queue:
        openQueue(destination.resourceId);
      case NotificationTarget.appointment:
        final id = destination.resourceId;
        if (id != null) {
          Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => AppointmentDetailScreen(
                store: widget.store,
                appointmentId: id,
              ),
            ),
          );
        }
      case NotificationTarget.invoice:
        if (destination.resourceId != null) {
          unawaited(openInvoiceVisit(destination.resourceId!));
        }
      case NotificationTarget.inbox:
        if (ModalRoute.of(context)?.isCurrent ?? false) openNotifications();
    }
  }

  @override
  Widget build(BuildContext context) => AutoRefresh(
    changes: widget.store.liveUpdates,
    refreshKey: tab,
    onRefresh: () => widget.store.refreshTab(tab),
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: IndexedStack(
              index: tab.index,
              children: [
                HomeScreen(
                  store: widget.store,
                  active: tab == PatientTab.home,
                  onCalendar: () => openCalendar(
                    status: AppointmentStatus.completed.apiValue,
                  ),
                  onBook: openBooking,
                  hasDraft: hasDraft,
                  onProfile: () => changeTab(PatientTab.profile),
                  onQueue: () => openQueue(),
                  onAppointment: openAppointment,
                  onNotifications: openNotifications,
                ),
                AppointmentsScreen(
                  key: ValueKey(calendarKey),
                  store: widget.store,
                  active: tab == PatientTab.appointments,
                  onBook: openBooking,
                  hasDraft: hasDraft,
                  onAppointment: openAppointment,
                  onNotifications: openNotifications,
                ),
                ProfileScreen(
                  store: widget.store,
                  onNotifications: openNotifications,
                  onEdit: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(store: widget.store),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (i) => changeTab(PatientTab.values[i]),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.blueSoft,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.blue),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: AppColors.blue),
            label: 'Lịch khám',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.blue),
            label: 'Cá nhân',
          ),
        ],
      ),
    ),
  );
}
