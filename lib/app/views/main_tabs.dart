import 'dart:async';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

import 'package:maternal_health_care/flow_screens.dart';
import 'package:maternal_health_care/tab_screens.dart';

import '../../features/billing/viewmodels/billing_view_model.dart';
import '../../features/notifications/models/notification_destination.dart';
import '../../core/widgets/auto_refresh.dart';

class MainTabs extends StatefulWidget {
  const MainTabs({super.key, required this.store});
  final AppStore store;
  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> with WidgetsBindingObserver {
  int tab = 0;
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
    unawaited(_pushTaps?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void changeTab(int index) {
    setState(() => tab = index);
  }

  void openAppointment(Appointment item) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          AppointmentDetailScreen(store: widget.store, appointment: item),
    ),
  );
  void openInvoice([
    InvoicePresentation invoice = const InvoicePresentation(),
  ]) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      settings: const RouteSettings(name: '/invoice-preview'),
      builder: (_) => InvoiceDetailScreen(
        updates: widget.store.liveUpdates,
        vm: InvoiceDetailViewModel(
          widget.store.dependencies.billing,
          invoice.invoiceId ??
              widget.store.billingVm.outstandingInvoice?.id ??
              '',
        ),
        onHome: () => changeTab(0),
      ),
    ),
  );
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
        Navigator.popUntil(context, (route) => route.isFirst);
        changeTab(2);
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
          openInvoice(InvoicePresentation(id: destination.resourceId));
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
              index: tab,
              children: [
                HomeScreen(
                  store: widget.store,
                  onTab: changeTab,
                  onAppointment: openAppointment,
                  onInvoice: () => openInvoice(),
                  onNotifications: openNotifications,
                ),
                AppointmentsScreen(
                  store: widget.store,
                  active: tab == 1,
                  onAppointment: openAppointment,
                  onNotifications: openNotifications,
                ),
                QueueScreen(
                  store: widget.store,
                  onAppointments: () => changeTab(1),
                  onNotifications: openNotifications,
                ),
                InvoicesScreen(
                  vm: widget.store.billingVm,
                  unreadCount: widget.store.notificationsVm.unreadCount,
                  onInvoice: openInvoice,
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
        selectedIndex: tab,
        onDestinationSelected: changeTab,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.blueSoft,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Lịch khám',
          ),
          NavigationDestination(
            icon: Icon(Icons.format_list_numbered_outlined),
            label: 'Hàng đợi',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Hóa đơn',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Cá nhân',
          ),
        ],
      ),
    ),
  );
}
