import 'package:maternal_health_care/core/network/json_response.dart';

DateTime? protobufTimestamp(dynamic value) {
  if (value == null) return null;
  final json = jsonObject(value);
  final seconds = int.parse(json['seconds'].toString());
  final nanos = json['nanos'] as int? ?? 0;
  return DateTime.fromMillisecondsSinceEpoch(
    seconds * 1000 + nanos ~/ 1000000,
    isUtc: true,
  ).toLocal();
}

class QueueTicket {
  const QueueTicket({
    required this.id,
    required this.code,
    required this.stage,
    required this.room,
    required this.state,
    required this.version,
    this.enqueuedAt,
    this.calledAt,
    this.ordinal,
  });
  final String id;
  final String code;
  final String stage;
  final String room;
  final String state;
  final String version;
  final DateTime? enqueuedAt;
  final DateTime? calledAt;
  final int? ordinal;
  factory QueueTicket.fromJson(Map<String, dynamic> json) => QueueTicket(
    id: (json['ticketId'] ?? json['id']) as String,
    code: json['ticketCode'] as String? ?? 'Chưa cấp số',
    stage: json['stageCode'] as String? ?? '',
    room: json['roomCode'] as String? ?? 'Chưa phân phòng',
    state: json['state'] as String,
    version: json['version'].toString(),
    enqueuedAt: protobufTimestamp(json['enqueuedAt']),
    calledAt: protobufTimestamp(json['calledAt']),
    ordinal: json['ordinal'] as int?,
  );
  String get stateLabel => switch (state) {
    'TICKET_STATE_WAITING' => 'Đang chờ',
    'TICKET_STATE_CALLED' => 'Đến lượt của bạn',
    'TICKET_STATE_IN_SERVICE' =>
      stage == 'CONSULTATION' ? 'Đang khám' : 'Đang phục vụ',
    'TICKET_STATE_COMPLETED' => 'Hoàn thành',
    'TICKET_STATE_SKIPPED' => 'Đã bỏ lượt',
    'TICKET_STATE_CANCELLED' => 'Đã hủy',
    _ => 'Đang cập nhật',
  };
  String get stageLabel => switch (stage) {
    'CONSULTATION' => 'Khám bác sĩ',
    'LAB' || 'LABORATORY' => 'Xét nghiệm',
    'IMAGING' => 'Chẩn đoán hình ảnh',
    'PHARMACY' => 'Nhà thuốc',
    _ => stage.isEmpty ? 'Lượt khám' : stage,
  };
}

class QueueJourney {
  const QueueJourney({
    required this.id,
    required this.appointmentId,
    required this.state,
    required this.version,
    required this.tickets,
  });
  final String id;
  final String? appointmentId;
  final String state;
  final String version;
  final List<QueueTicket> tickets;
  QueueTicket? get activeTicket {
    for (final state in [
      'TICKET_STATE_CALLED',
      'TICKET_STATE_IN_SERVICE',
      'TICKET_STATE_WAITING',
    ]) {
      final current = tickets.where((t) => t.state == state).firstOrNull;
      if (current != null) return current;
    }
    return null;
  }

  /// Retain the last known outcome without treating it as a live call.
  QueueTicket? get displayTicket {
    final active = activeTicket;
    if (active != null) return active;
    QueueTicket? latest;
    for (final ticket in tickets) {
      if (latest?.enqueuedAt == null ||
          (ticket.enqueuedAt != null &&
              !ticket.enqueuedAt!.isBefore(latest!.enqueuedAt!))) {
        latest = ticket;
      }
    }
    return latest;
  }

  factory QueueJourney.fromJson(Map<String, dynamic> json) => QueueJourney(
    id: (json['journeyId'] ?? json['id']) as String,
    appointmentId: json['appointmentId'] as String?,
    state: json['state'] as String,
    version: json['version'].toString(),
    tickets: (json['tickets'] as List? ?? [])
        .map((value) => QueueTicket.fromJson(jsonObject(value)))
        .toList(),
  );
}
