import '../widgets/visit_overview.dart';
import '../viewmodels/appointments_view_model.dart';
import '../../queue/views/queue_screen.dart';
import '../../queue/widgets/queue_card.dart';
import '../../health/views/visit_results.dart';
import '../../billing/views/visit_invoices.dart';
import '../../../core/widgets/auto_refresh.dart';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

class AppointmentDetailScreen extends StatefulWidget {
  const AppointmentDetailScreen({
    super.key,
    required this.store,
    this.appointment,
    this.appointmentId,
  }) : assert(appointment != null || appointmentId != null);
  final AppStore store;
  final Appointment? appointment;
  final String? appointmentId;
  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  late final AppointmentDetailViewModel vm;
  Appointment? get item => vm.item;
  String? get error => vm.error;
  bool get loading => vm.loading;
  @override
  void initState() {
    super.initState();
    vm = AppointmentDetailViewModel(
      repository: widget.store.dependencies.appointments,
      health: widget.store.dependencies.health,
      billing: widget.store.dependencies.billing,
      patientId: widget.store.patient!.id,
      id: widget.appointmentId ?? widget.appointment!.id,
    );
    vm.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> load({bool background = false}) async {
    await vm.load(background: background);
    if (!mounted) return;
    if (item?.status == AppointmentStatus.checkedIn ||
        item?.status == AppointmentStatus.inClinicalCare) {
      await widget.store.queueVm.refresh(background: true);
    }
  }

  @override
  void dispose() {
    vm.removeListener(_changed);
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appointment = item;
    final patient = widget.store.patient;
    if (patient == null || patient.id != vm.patientId) {
      return const SizedBox.shrink();
    }
    return AutoRefresh(
      changes: widget.store.liveUpdates,
      onRefresh: () => load(background: true),
      child: Scaffold(
        appBar: AppBar(title: const Text('Chi tiết lịch khám')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppRefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  children: [
                    if (loading)
                      const SkeletonList(count: 2)
                    else if (error != null)
                      ErrorCard(error!, onRetry: load)
                    else if (appointment != null) ...[
                      VisitOverview(appointment: appointment, patient: patient),
                      if (appointment.status == AppointmentStatus.checkedIn ||
                          appointment.status ==
                              AppointmentStatus.inClinicalCare)
                        ListenableBuilder(
                          listenable: widget.store.queueVm,
                          builder: (context, _) {
                            final queue = widget.store.queue;
                            if (queue == null ||
                                queue.appointmentId != appointment.id) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: QueueCard(
                                ticket: queue.displayTicket,
                                preparing: queue.displayTicket == null,
                                footer: widget.store.queueError == null
                                    ? null
                                    : const Text(
                                        'Chưa cập nhật được lượt khám. Đang hiển thị dữ liệu lần trước.',
                                        style: AppText.small,
                                      ),
                                onFollow: () => Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => QueueScreen(
                                      store: widget.store,
                                      resourceId: appointment.id,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      if (appointment.status == AppointmentStatus.completed)
                        if (vm.resultsLoading)
                          const _LoadingSection('Kết quả khám bệnh')
                        else if (vm.resultsError != null)
                          _RetrySection(
                            'Kết quả khám bệnh',
                            vm.resultsError!,
                            load,
                          )
                        else if (vm.results != null)
                          VisitResults(
                            store: widget.store,
                            results: vm.results!,
                            reload: load,
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Text(
                              'Chưa có kết quả được công bố.',
                              style: AppText.body,
                            ),
                          ),
                      if (appointment.status.isScheduled) ...[
                        const SectionHeading('Chuẩn bị trước buổi khám'),
                        const Panel(
                          child: Text(
                            'Mang theo giấy tờ tùy thân, mã lịch hẹn và kết quả khám trước đây nếu có.',
                            style: AppText.body,
                          ),
                        ),
                        const SizedBox(height: 16),
                        AppButton(
                          'Đổi lịch khám',
                          secondary: true,
                          icon: Icons.calendar_month_outlined,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AppointmentActionPlaceholderScreen(
                                    appointment: appointment,
                                    reschedule: true,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        AppButton(
                          'Hủy lịch khám',
                          danger: true,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AppointmentActionPlaceholderScreen(
                                    appointment: appointment,
                                    reschedule: false,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Bản xem trước · liên hệ phòng khám để thực hiện hủy/đổi lịch.',
                          style: AppText.small,
                        ),
                      ],
                      if (vm.invoicesLoading)
                        const _LoadingSection('Hóa đơn')
                      else if (vm.invoicesError != null)
                        _RetrySection('Hóa đơn', vm.invoicesError!, load)
                      else if (vm.invoices.isNotEmpty)
                        VisitInvoices(items: vm.invoices),
                      VisitTimeline(appointment: appointment),
                    ],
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

class _LoadingSection extends StatelessWidget {
  const _LoadingSection(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(title),
      const LinearProgressIndicator(minHeight: 2),
    ],
  );
}

class _RetrySection extends StatelessWidget {
  const _RetrySection(this.title, this.message, this.retry);
  final String title, message;
  final Future<void> Function() retry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(title),
      ErrorCard(message, onRetry: retry),
    ],
  );
}
