import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/widgets/auto_refresh.dart';
import '../widgets/queue_section.dart';
import '../widgets/queue_card.dart';
import '../../appointments/views/appointment_detail_screen.dart';

class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key, required this.store, this.resourceId});
  final AppStore store;
  final String? resourceId;
  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  Appointment? resolved;
  String? tracked;
  bool matchesTicket(QueueJourney journey) {
    final id = widget.resourceId;
    return id == null ||
        (tracked != null && tracked == journey.appointmentId) ||
        id == journey.id ||
        id == journey.appointmentId ||
        journey.tickets.any((t) => t.id == id);
  }

  void track() {
    final active = widget.store.queue;
    if (active != null && matchesTicket(active)) tracked = active.appointmentId;
  }

  @override
  void initState() {
    super.initState();
    track();
    widget.store.queueVm.addListener(track);
  }

  @override
  void dispose() {
    widget.store.queueVm.removeListener(track);
    super.dispose();
  }

  Future<void> refresh() async {
    final store = widget.store;
    await store.queueVm.refresh(background: true);
    if (!mounted || store.queueError != null) return;
    final id = tracked;
    if (id == null ||
        resolved?.status == AppointmentStatus.completed ||
        (store.queue != null && store.appointments.any((a) => a.id == id))) {
      return;
    }
    try {
      final value = await store.dependencies.appointments.detail(id);
      if (mounted && tracked == value.id) setState(() => resolved = value);
    } catch (_) {
      // Never assume that a missing active journey means a completed visit.
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AutoRefresh(
      changes: store.liveUpdates,
      onRefresh: refresh,
      child: Scaffold(
        appBar: AppBar(title: const Text('Lượt khám của bạn')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store.queueVm,
            builder: (context, _) {
              final journey = store.queue;
              final matches = journey != null && matchesTicket(journey);
              final completed = resolved;
              final appointment =
                  store.appointments
                      .where((a) => a.id == journey?.appointmentId)
                      .firstOrNull ??
                  (resolved?.id == journey?.appointmentId ? resolved : null);
              return AppRefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (matches) ...[
                      QueueSection(store: store),
                      const SizedBox(height: 12),
                      QueueTimeline(journey: journey, appointment: appointment),
                    ] else if (completed != null &&
                        completed.status == AppointmentStatus.completed) ...[
                      Text(completed.service, style: AppText.section),
                      const SizedBox(height: 12),
                      QueueTimeline(journey: null, appointment: completed),
                      const SizedBox(height: 16),
                      AppButton(
                        'Xem kết quả khám',
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppointmentDetailScreen(
                              store: store,
                              appointment: completed,
                            ),
                          ),
                        ),
                      ),
                    ] else if (store.queueLoading)
                      const SkeletonList(count: 1)
                    else if (store.queueError != null)
                      ErrorCard(store.queueError!, onRetry: store.refreshQueue)
                    else
                      const EmptyMessage(
                        'Lượt khám không còn hoạt động',
                        'Bạn có thể xem lại thông tin trong Lịch khám.',
                        icon: Icons.event_available_outlined,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
