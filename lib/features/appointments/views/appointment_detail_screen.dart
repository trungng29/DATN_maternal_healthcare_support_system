import '../viewmodels/appointments_view_model.dart';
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
  });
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
      widget.store.dependencies.appointments,
      widget.appointmentId ?? widget.appointment!.id,
    );
    vm.addListener(_changed);
    vm.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() => vm.load();
  @override
  void dispose() {
    vm.removeListener(_changed);
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appointment = item;
    return AutoRefresh(
      changes: widget.store.liveUpdates,
      onRefresh: () => vm.load(background: true),
      child: Scaffold(
        appBar: AppBar(title: const Text('Chi tiết lịch khám')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AppRefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (loading)
                      const SkeletonList(count: 2)
                    else if (error != null)
                      ErrorCard(error!, onRetry: load)
                    else if (appointment != null) ...[
                      Panel(
                        color: AppColors.blueSoft,
                        shadow: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill(
                              appointment.statusLabel,
                              tone: appointmentTone(appointment),
                            ),
                            const SizedBox(height: 8),
                            Text(appointment.code, style: AppText.small),
                            const SizedBox(height: 13),
                            Text(appointment.service, style: AppText.pageTitle),
                            const SizedBox(height: 5),
                            Text(appointment.doctor, style: AppText.small),
                          ],
                        ),
                      ),
                      const SizedBox(height: 13),
                      Panel(
                        child: Column(
                          children: [
                            InfoPair(
                              'Ngày khám',
                              formatDate(appointment.startAt),
                            ),
                            InfoPair(
                              'Giờ khám',
                              '${formatTime(appointment.startAt)} – ${formatTime(appointment.endAt)}',
                            ),
                            InfoPair('Bác sĩ', appointment.doctor),
                            InfoPair(
                              'Chuyên khoa',
                              appointment.specialty ?? '—',
                            ),
                            InfoPair('Phòng', appointment.room),
                            if (appointment.estimatedTotal != null)
                              InfoPair(
                                'Chi phí dự kiến',
                                formatMoney(appointment.estimatedTotal!),
                              ),
                            if (appointment.cancellationReason != null)
                              InfoPair(
                                'Lý do hủy',
                                appointment.cancellationReason!,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 13),
                      const Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chuẩn bị trước buổi khám',
                              style: AppText.cardTitle,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Hướng dẫn chuẩn bị cụ thể sẽ được phòng khám cập nhật.',
                              style: AppText.body,
                            ),
                          ],
                        ),
                      ),
                      if (appointment.status.isScheduled) ...[
                        const SizedBox(height: 18),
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
