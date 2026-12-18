import '../../../models.dart';

enum HomeFocus { journey, scheduled, completed, booking }

/// Pick one primary action. A current ticket and a future appointment can coexist.
class HomeOverview {
  HomeOverview({
    required this.now,
    required this.journey,
    required this.latest,
    this.historyStale = false,
    required Appointment? upcoming,
  }) : next =
           upcoming != null &&
               upcoming.status.isScheduled &&
               upcoming.id != journey?.appointmentId &&
               upcoming.id != latest?.id
           ? upcoming
           : null;

  final DateTime now;
  final QueueJourney? journey;
  final Appointment? next;
  final Appointment? latest;
  final bool historyStale;

  HomeFocus get focus {
    if (journey != null) return HomeFocus.journey;
    if (next != null && isClinicToday(next!.startAt, now: now)) {
      return HomeFocus.scheduled;
    }
    if (!historyStale &&
        latest != null &&
        isClinicToday(latest!.startAt, now: now)) {
      return HomeFocus.completed;
    }
    return next == null ? HomeFocus.booking : HomeFocus.scheduled;
  }

  String get dayLabel {
    final vn = clinicTime(now);
    const weekdays = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];
    return '${weekdays[vn.weekday - 1]}, ${vn.day} tháng ${vn.month}';
  }

  String get appointmentDay {
    final start = next!.startAt;
    final days = clinicMidnight(start).difference(clinicMidnight(now)).inDays;
    final prefix = switch (days) {
      0 => 'Hôm nay',
      1 => 'Ngày mai',
      _ => 'Lịch khám sắp tới',
    };
    return '$prefix · ${formatDate(clinicTime(start))}';
  }

  static String location(Appointment a) => [
    if (a.status == AppointmentStatus.reassignmentRequired)
      'Đang phân công lại bác sĩ'
    else if (a.doctorId != null && a.doctor != 'Chưa có thông tin bác sĩ')
      a.doctor,
    if (a.status != AppointmentStatus.reassignmentRequired &&
        a.room != 'Chưa phân phòng')
      a.room,
  ].join(' · ');

  /// Use the real event times only. A ticket being queued is not check-in time.
  List<({String label, DateTime? time})> get progress {
    final ticket = journey?.displayTicket;
    if (ticket == null) return [(label: 'Đã tiếp nhận', time: null)];
    final stage = ticket.stageLabel;
    final events = <({String label, DateTime? time})>[
      (label: 'Đã tiếp nhận', time: null),
      if (ticket.enqueuedAt != null || ticket.state == 'TICKET_STATE_WAITING')
        (label: 'Chờ · $stage', time: ticket.enqueuedAt),
      if (ticket.calledAt != null || ticket.state == 'TICKET_STATE_CALLED')
        (label: 'Đã gọi số · $stage', time: ticket.calledAt),
      if (ticket.state == 'TICKET_STATE_IN_SERVICE' ||
          journey?.activeTicket == null)
        (label: ticket.stateLabel, time: null),
    ];
    return events.length <= 2 ? events : events.sublist(events.length - 2);
  }
}
