import 'package:maternal_health_care/core/network/json_response.dart';

enum AppointmentStatus {
  booked('BOOKED', 'Đã đặt lịch'),
  reassignmentRequired('REASSIGNMENT_REQUIRED', 'Chờ phân công lại'),
  checkedIn('CHECKED_IN', 'Đã tiếp nhận'),
  inClinicalCare('IN_CLINICAL_CARE', 'Đang khám'),
  completed('COMPLETED', 'Đã hoàn thành'),
  cancelled('CANCELLED', 'Đã hủy'),
  noShow('NO_SHOW', 'Vắng mặt'),
  unknown('', 'Đang cập nhật');

  const AppointmentStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;
  static AppointmentStatus parse(String value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => unknown,
  );
  bool get isScheduled => this == booked || this == reassignmentRequired;
}

class Appointment {
  const Appointment({
    required this.id,
    required this.code,
    required this.service,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.version,
    required this.room,
    this.doctorId,
    this.doctor = 'Chưa có thông tin bác sĩ',
    this.estimatedTotal,
    this.cancellationReason,
    this.specialtyId,
    this.specialty,
    this.encounterId,
    this.patientId,
    this.reasonForVisit,
    this.channel,
    this.selectionMode,
    this.roomCode,
    this.createdAt,
    this.checkedInAt,
    this.clinicalStartedAt,
    this.completedAt,
    this.cancelledAt,
    this.rescheduleCount = 0,
  });
  final String id;
  final String code;
  final String service;
  final DateTime startAt;
  final DateTime endAt;
  final AppointmentStatus status;
  final int version;
  final String room;
  final String? doctorId;
  final String doctor;
  final int? estimatedTotal;
  final String? cancellationReason;
  final String? specialtyId;
  final String? specialty;
  final String? encounterId;
  final String? patientId, reasonForVisit, channel, selectionMode, roomCode;
  final DateTime? createdAt,
      checkedInAt,
      clinicalStartedAt,
      completedAt,
      cancelledAt;
  final int rescheduleCount;
  String get statusLabel => status.label;
  factory Appointment.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '');
    final pricing = json['pricing'] == null
        ? null
        : jsonObject(json['pricing']);
    return Appointment(
      id: json['id'] as String,
      code: json['appointmentCode'] as String,
      encounterId: json['encounterId'] as String?,
      patientId: json['patientId'] as String?,
      reasonForVisit: (json['reasonForVisit'] as String?)?.trim(),
      channel: json['channel'] as String?,
      selectionMode: json['selectionMode'] as String?,
      roomCode: json['roomCode'] as String?,
      createdAt: time('createdAt'),
      checkedInAt: time('checkedInAt') ?? time('checkInAt'),
      clinicalStartedAt: time('clinicalStartedAt'),
      completedAt: time('completedAt'),
      cancelledAt: time('cancelledAt'),
      rescheduleCount: json['rescheduleCount'] as int? ?? 0,
      service: pricing?['serviceName'] as String? ?? 'Lịch khám',
      startAt: DateTime.parse(json['startAt'] as String).toLocal(),
      endAt: DateTime.parse(json['endAt'] as String).toLocal(),
      status: AppointmentStatus.parse(json['status'] as String),
      version: json['version'] as int,
      room:
          json['roomName'] as String? ??
          json['roomCode'] as String? ??
          'Chưa phân phòng',
      doctorId: json['assignedDoctorId'] as String?,
      estimatedTotal: pricing?['estimatedTotalMinor'] as int?,
      cancellationReason: json['cancellationReason'] as String?,
      specialtyId: json['specialtyId'] as String?,
      specialty: json['specialtyName'] as String?,
    );
  }
  Appointment withDoctor(String name, {String? specialtyName}) => Appointment(
    id: id,
    code: code,
    service: service,
    startAt: startAt,
    endAt: endAt,
    status: status,
    version: version,
    room: room,
    doctorId: doctorId,
    doctor: name,
    estimatedTotal: estimatedTotal,
    cancellationReason: cancellationReason,
    specialtyId: specialtyId,
    specialty: specialtyName ?? specialty,
    encounterId: encounterId,
    patientId: patientId,
    reasonForVisit: reasonForVisit,
    channel: channel,
    selectionMode: selectionMode,
    roomCode: roomCode,
    createdAt: createdAt,
    checkedInAt: checkedInAt,
    clinicalStartedAt: clinicalStartedAt,
    completedAt: completedAt,
    cancelledAt: cancelledAt,
    rescheduleCount: rescheduleCount,
  );
}
