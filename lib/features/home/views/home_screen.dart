import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../chat/views/chat_screen.dart';
import '../../profile/widgets/patient_avatar.dart';
import '../models/home_overview.dart';
import '../widgets/home_medicine.dart';
import '../widgets/home_sheets.dart';
import '../widgets/overview_cards.dart';
import '../widgets/pregnancy_support.dart';

/// The shell should show the call banner only when the home card is out of view.
class HomeCardVisibility extends Notification {
  const HomeCardVisibility(this.visible);
  final bool visible;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.active,
    required this.onCalendar,
    required this.onBook,
    required this.hasDraft,
    required this.onProfile,
    required this.onQueue,
    required this.onAppointment,
    required this.onNotifications,
  });

  final AppStore store;
  final bool active;
  final bool hasDraft;
  final ValueChanged<Appointment> onAppointment;
  final VoidCallback onCalendar, onBook, onProfile, onQueue, onNotifications;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  AppStore get store => widget.store;
  String get book => widget.hasDraft ? 'Tiếp tục đặt lịch' : 'Đặt lịch khám';
  Timer? _clock;
  DateTime _today = clinicMidnight(DateTime.now());
  final _scroll = ScrollController();
  bool _routeVisible = false;
  bool _reported = false;

  void _reportVisibility() {
    if (!mounted) return;
    final visible =
        widget.active &&
        _routeVisible &&
        _scroll.hasClients &&
        _scroll.offset <= 72;
    if (visible == _reported) return;
    _reported = visible;
    HomeCardVisibility(visible).dispatch(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_reportVisibility);
    _scheduleClock();
  }

  void _scheduleClock() {
    _clock?.cancel();
    final now = DateTime.now();
    // Advance the displayed minute without asking the server for each tick.
    final wait =
        const Duration(minutes: 1) -
        Duration(seconds: now.second, milliseconds: now.millisecond);
    _clock = Timer(wait, _tick);
  }

  void _tick() {
    if (!mounted) return;
    final day = clinicMidnight(DateTime.now());
    if (day != _today && store.patient != null) {
      _today = day;
      unawaited(store.today.reload(store.patient!.id, background: true));
      unawaited(store.appointmentsVm.loadUpcoming(background: true));
    }
    setState(() {});
    _scheduleClock();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
    } else {
      _clock?.cancel();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _hero(HomeOverview data) {
    switch (data.focus) {
      case HomeFocus.journey:
        final ticket = data.journey!.displayTicket;
        final called = ticket?.state == 'TICKET_STATE_CALLED';
        return Semantics(
          liveRegion: called,
          child: OverviewHero(
            icon: called
                ? Icons.notifications_active_outlined
                : Icons.confirmation_number_outlined,
            label: ticket?.stateLabel ?? 'Đã tiếp nhận',
            title: ticket == null
                ? 'Đang chuẩn bị lượt khám'
                : '${ticket.code} · ${ticket.room}',
            subtitle: ticket == null
                ? 'Phòng khám sẽ cập nhật số thứ tự tại đây.'
                : called && ticket.room != 'Chưa phân phòng'
                ? 'Mời bạn vào phòng · ${ticket.stageLabel}'
                : ticket.stageLabel,
            called: called,
            action: 'Theo dõi lượt khám',
            onTap: widget.onQueue,
          ),
        );
      case HomeFocus.scheduled:
        final item = data.next!;
        return OverviewHero(
          icon: Icons.event_available_outlined,
          label: data.appointmentDay,
          title:
              '${formatTime(clinicTime(item.startAt))} – ${formatTime(clinicTime(item.endAt))}',
          subtitle: item.service,
          details: HomeOverview.location(item),
          action: 'Chi tiết lịch khám',
          onTap: () => widget.onAppointment(item),
        );
      case HomeFocus.completed:
        final visit = data.latest!;
        return OverviewHero(
          icon: Icons.assignment_turned_in_outlined,
          label: 'Đã khám hôm nay · ${formatDate(clinicTime(visit.startAt))}',
          title: visit.service,
          subtitle: HomeOverview.location(visit).isEmpty
              ? 'Xem kết quả khi phòng khám cập nhật.'
              : HomeOverview.location(visit),
          action: 'Xem hồ sơ lần khám',
          onTap: () => widget.onAppointment(visit),
        );
      case HomeFocus.booking:
        return OverviewHero(
          icon: Icons.calendar_month_outlined,
          label: widget.hasDraft ? 'Đang đặt lịch' : 'Đặt lịch trực tuyến',
          title: widget.hasDraft
              ? 'Tiếp tục từ bước đang chọn'
              : 'Chọn lịch khám phù hợp',
          subtitle: widget.hasDraft
              ? 'Kiểm tra lại thông tin và khung giờ trước khi xác nhận.'
              : 'Chọn dịch vụ, bác sĩ và khung giờ còn trống.',
          action: book,
          onTap: widget.onBook,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    _routeVisible = ModalRoute.isCurrentOf(context) ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reportVisibility());
    final patient = store.patient!;
    final vm = store.appointmentsVm;
    final now = DateTime.now();
    final data = HomeOverview(
      now: now,
      journey: store.queue,
      latest: vm.latestVisit,
      historyStale: vm.historyError != null,
      upcoming: store.nextAppointment,
    );
    final focus = data.focus;
    final next = data.next;
    final latest = data.latest;
    final hasDoses =
        store.today.groupsAt(now).isNotEmpty || store.today.loadFailed;
    final loading =
        focus == HomeFocus.booking &&
        (vm.upcomingLoading || (store.queueLoading && !store.queueLoaded));
    final firstTime =
        !loading &&
        focus == HomeFocus.booking &&
        latest == null &&
        vm.historyLoaded &&
        vm.historyError == null &&
        vm.upcomingError == null &&
        store.queueLoaded &&
        store.queueError == null;
    final questions = switch (focus) {
      HomeFocus.completed => [
        ChatScreen.followUp,
        if (!hasDoses && next == null) ChatScreen.milestones,
      ],
      HomeFocus.scheduled || HomeFocus.journey => [ChatScreen.askDoctor],
      HomeFocus.booking when firstTime => [
        ChatScreen.firstVisit,
        ChatScreen.milestones,
      ],
      _ => [ChatScreen.milestones, ChatScreen.askDoctor],
    };
    return AppRefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          store.profile.refresh(),
          store.loadUpcoming(),
          store.refreshQueue(),
          store.today.reload(patient.id),
          store.notificationsVm.load(),
        ]);
      },
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onProfile,
                  borderRadius: BorderRadius.circular(16),
                  child: Row(
                    children: [
                      PatientAvatar(
                        patient: patient,
                        bytes: store.profile.avatarBytes,
                        radius: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.dayLabel,
                              style: AppText.small.copyWith(
                                fontSize: 12,
                                color: AppColors.brandSlate,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Chào ${patient.name}',
                              style: AppText.section,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: widget.onNotifications,
                badge: store.notificationsVm.unreadCount,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (loading) const SkeletonList(count: 1) else _hero(data),
          if (store.queueError != null) ...[
            const SizedBox(height: 12),
            ErrorCard(
              'Chưa cập nhật được lượt khám.',
              onRetry: store.refreshQueue,
            ),
          ],
          if (vm.upcomingError != null) ...[
            const SizedBox(height: 12),
            ErrorCard(
              'Chưa cập nhật được lịch hẹn.',
              onRetry: store.loadUpcoming,
            ),
          ],
          if (focus == HomeFocus.journey) ...[
            OverviewHeader(
              'Tiến trình hôm nay',
              action: book,
              onTap: widget.onBook,
            ),
            VisitProgress(data),
          ],
          if (focus == HomeFocus.scheduled && next != null) ...[
            OverviewHeader(
              'Trước khi đến khám',
              action: widget.hasDraft ? book : 'Đặt lịch khác',
              onTap: widget.onBook,
            ),
            if (next.code.trim().isNotEmpty && vm.upcomingError == null)
              OverviewRow(
                icon: Icons.confirmation_number_outlined,
                title: 'Mở mã lịch hẹn',
                subtitle: 'Xuất trình tại quầy tiếp đón',
                onTap: () => showOverviewSheet(
                  context,
                  AppointmentCodeSheet(store: store, appointmentId: next.id),
                ),
              ),
            const SizedBox(height: 10),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              color: AppColors.blueSoft,
              borderColor: AppColors.blueSoft,
              radius: 14,
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 19,
                    color: AppColors.blue,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Đến sớm 10–15 phút, mang theo CCCD/CMND.',
                      style: AppText.small.copyWith(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasDoses) ...[
            OverviewHeader(
              'Lịch thuốc hôm nay',
              action: focus == HomeFocus.completed ? book : null,
              onTap: widget.onBook,
            ),
            HomeMedicine(
              schedule: store.today,
              patientId: patient.id,
              now: now,
            ),
          ] else if (focus == HomeFocus.completed) ...[
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, size) {
                final history = AppButton(
                  'Lịch sử khám',
                  secondary: true,
                  icon: Icons.history,
                  onPressed: widget.onCalendar,
                );
                final booking = AppButton(
                  book,
                  secondary: true,
                  icon: Icons.add_rounded,
                  onPressed: widget.onBook,
                );
                if (size.maxWidth < 324 ||
                    MediaQuery.textScalerOf(context).scale(14) > 16 ||
                    widget.hasDraft) {
                  return Column(
                    children: [history, const SizedBox(height: 8), booking],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: history),
                    const SizedBox(width: 10),
                    Expanded(child: booking),
                  ],
                );
              },
            ),
          ],
          if (next != null && focus != HomeFocus.scheduled) ...[
            const OverviewHeader('Lịch khám tiếp theo'),
            OverviewRow(
              icon: Icons.event_outlined,
              title: next.service,
              subtitle:
                  '${formatTime(clinicTime(next.startAt))} · ${formatDate(clinicTime(next.startAt))}',
              onTap: () => widget.onAppointment(next),
            ),
          ],
          if (vm.historyError != null) ...[
            const SizedBox(height: 12),
            ErrorCard(
              'Chưa cập nhật được lịch sử khám.',
              onRetry: store.loadUpcoming,
            ),
          ],
          if (focus == HomeFocus.booking && latest != null) ...[
            OverviewHeader(
              'Lần khám gần nhất',
              action: 'Xem lịch sử',
              onTap: widget.onCalendar,
            ),
            OverviewRow(
              icon: Icons.description_outlined,
              title: latest.service,
              subtitle:
                  '${formatDate(clinicTime(latest.startAt))} · Xem hồ sơ và kết quả',
              onTap: () => widget.onAppointment(latest),
            ),
          ] else if (firstTime) ...[
            const OverviewHeader('Trước buổi khám đầu tiên'),
            OverviewRow(
              icon: Icons.fact_check_outlined,
              title: 'Lần đầu đến Tâm An?',
              subtitle: 'Từ đặt lịch đến nhận kết quả',
              onTap: () => showOverviewSheet(context, const FirstVisitSheet()),
            ),
          ],
          PregnancySupport(questions: questions),
        ],
      ),
    );
  }
}
