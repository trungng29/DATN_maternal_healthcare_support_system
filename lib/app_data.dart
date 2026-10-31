import 'package:flutter/foundation.dart';

enum AppointmentStatus { confirmed, waitingCheckIn, completed, cancelled }

enum InvoiceStatus { unpaid, paid, cancelled }

class Patient {
  Patient({
    required this.name,
    required this.email,
    required this.phone,
    required this.dateOfBirth,
    required this.address,
  });

  String name;
  final String email;
  String phone;
  DateTime dateOfBirth;
  String address;
  final String nationalIdMasked = '•••• •••• 1234';

  String get initials {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length < 2) return name.isEmpty ? '?' : name[0].toUpperCase();
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  int get completion =>
      [
        name.isNotEmpty,
        phone.isNotEmpty,
        address.isNotEmpty,
        true,
        false,
      ].where((value) => value).length *
      20;
}

class Appointment {
  Appointment({
    required this.code,
    required this.service,
    required this.doctor,
    required this.specialty,
    required this.date,
    required this.time,
    required this.location,
    required this.room,
    required this.status,
    this.preparation =
        'Vui lòng có mặt trước giờ hẹn 15 phút và mang theo giấy tờ tùy thân.',
  });

  final String code;
  final String service;
  final String doctor;
  final String specialty;
  DateTime date;
  String time;
  final String location;
  final String room;
  AppointmentStatus status;
  final String preparation;

  String get statusLabel => switch (status) {
    AppointmentStatus.confirmed => 'Đã xác nhận',
    AppointmentStatus.waitingCheckIn => 'Đang chờ check-in',
    AppointmentStatus.completed => 'Đã hoàn thành',
    AppointmentStatus.cancelled => 'Đã hủy',
  };
  bool get canCancel =>
      status == AppointmentStatus.confirmed ||
      status == AppointmentStatus.waitingCheckIn;
}

class InvoiceLine {
  const InvoiceLine(this.name, this.quantity, this.amount);
  final String name;
  final int quantity;
  final int amount;
}

class Invoice {
  Invoice({
    required this.code,
    required this.appointmentCode,
    required this.description,
    required this.createdAt,
    required this.dueDate,
    required this.total,
    required this.paid,
    required this.status,
    required this.items,
    this.paidAt,
    this.paymentMethod,
    this.transactionCode,
  });

  final String code;
  final String appointmentCode;
  final String description;
  final DateTime createdAt;
  final DateTime dueDate;
  final int total;
  int paid;
  InvoiceStatus status;
  final List<InvoiceLine> items;
  DateTime? paidAt;
  String? paymentMethod;
  String? transactionCode;
  int get remaining => status == InvoiceStatus.cancelled ? 0 : total - paid;
  String get statusLabel => switch (status) {
    InvoiceStatus.unpaid => 'Chờ thanh toán',
    InvoiceStatus.paid => 'Đã thanh toán',
    InvoiceStatus.cancelled => 'Đã hủy',
  };
}

enum NoticeType { queue, appointment, invoice, payment, general }

class Notice {
  Notice(
    this.type,
    this.title,
    this.body,
    this.timeLabel, {
    this.unread = true,
  });
  final NoticeType type;
  final String title;
  final String body;
  final String timeLabel;
  bool unread;
}

class QueueInfo {
  QueueInfo({
    required this.appointmentCode,
    required this.ticket,
    required this.stage,
    required this.room,
    required this.currentNumber,
    required this.patientNumber,
    required this.peopleAhead,
    required this.waitMinutes,
    required this.progress,
  });
  final String appointmentCode;
  final String ticket;
  final String stage;
  final String room;
  final int currentNumber;
  final int patientNumber;
  final int peopleAhead;
  final int waitMinutes;
  final double progress;
  String lastUpdated = 'vừa xong';
}

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String formatMoney(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} ₫';

/// Frontend demo state only. No network, database, or payment provider is used.
class AppStore extends ChangeNotifier {
  final patient = Patient(
    name: 'Nguyễn Minh Anh',
    email: 'minhanh@example.com',
    phone: '090 123 4567',
    dateOfBirth: DateTime(1995, 8, 14),
    address: '12 Nguyễn Du, Quận 1, TP. Hồ Chí Minh',
  );

  final appointments = <Appointment>[
    Appointment(
      code: 'AT-061126',
      service: 'Khám thai định kỳ',
      doctor: 'BS. Lê Thu Hà',
      specialty: 'Sản khoa',
      date: DateTime(2026, 11, 6),
      time: '14:30',
      location: 'Phòng khám Nội',
      room: 'Phòng 02',
      status: AppointmentStatus.confirmed,
    ),
    Appointment(
      code: 'AT-311026',
      service: 'Khám bác sĩ',
      doctor: 'BS. Lê Thu Hà',
      specialty: 'Sản khoa',
      date: DateTime(2026, 10, 31),
      time: '08:00',
      location: 'Phòng khám Nội',
      room: 'Phòng 02',
      status: AppointmentStatus.waitingCheckIn,
    ),
    Appointment(
      code: 'AT-180926',
      service: 'Khám tổng quát',
      doctor: 'BS. Trần Hoàng Nam',
      specialty: 'Nội tổng quát',
      date: DateTime(2026, 9, 18),
      time: '09:15',
      location: 'Khu A',
      room: 'Phòng 05',
      status: AppointmentStatus.completed,
    ),
    Appointment(
      code: 'AT-040926',
      service: 'Tư vấn dinh dưỡng',
      doctor: 'CN. Phạm Ngọc Mai',
      specialty: 'Dinh dưỡng',
      date: DateTime(2026, 9, 4),
      time: '10:00',
      location: 'Khu B',
      room: 'Phòng 01',
      status: AppointmentStatus.cancelled,
    ),
  ];

  final invoices = <Invoice>[
    Invoice(
      code: 'INV-2026-1029',
      appointmentCode: 'AT-061126',
      description: 'Khám thai định kỳ',
      createdAt: DateTime(2026, 10, 29),
      dueDate: DateTime(2026, 11, 6),
      total: 1250000,
      paid: 0,
      status: InvoiceStatus.unpaid,
      items: [
        const InvoiceLine('Phí khám sản khoa', 1, 850000),
        const InvoiceLine('Siêu âm thai 2D', 1, 400000),
      ],
    ),
    Invoice(
      code: 'INV-2026-0918',
      appointmentCode: 'AT-180926',
      description: 'Khám tổng quát',
      createdAt: DateTime(2026, 9, 18),
      dueDate: DateTime(2026, 9, 18),
      total: 680000,
      paid: 680000,
      status: InvoiceStatus.paid,
      paidAt: DateTime(2026, 9, 18, 9, 42),
      paymentMethod: 'Chuyển khoản',
      transactionCode: 'AT-MOCK-180926',
      items: [
        const InvoiceLine('Phí khám nội tổng quát', 1, 480000),
        const InvoiceLine('Xét nghiệm máu cơ bản', 1, 200000),
      ],
    ),
    Invoice(
      code: 'INV-2026-0904',
      appointmentCode: 'AT-040926',
      description: 'Tư vấn dinh dưỡng',
      createdAt: DateTime(2026, 9, 4),
      dueDate: DateTime(2026, 9, 4),
      total: 350000,
      paid: 0,
      status: InvoiceStatus.cancelled,
      items: [const InvoiceLine('Tư vấn dinh dưỡng', 1, 350000)],
    ),
  ];

  final notices = <Notice>[
    Notice(
      NoticeType.queue,
      'Hàng đợi đã cập nhật',
      'Bạn còn 5 số phía trước. Dự kiến chờ khoảng 25 phút.',
      '5 phút trước',
    ),
    Notice(
      NoticeType.appointment,
      'Nhắc lịch khám sắp tới',
      'Khám thai định kỳ ngày 06/11/2026 lúc 14:30.',
      '2 giờ trước',
    ),
    Notice(
      NoticeType.invoice,
      'Bạn có hóa đơn mới',
      'Hóa đơn INV-2026-1029 đang chờ thanh toán.',
      'Hôm qua',
      unread: false,
    ),
    Notice(
      NoticeType.payment,
      'Thanh toán thành công',
      'Hóa đơn INV-2026-0918 đã được ghi nhận.',
      '18/09/2026',
      unread: false,
    ),
  ];

  final queue = QueueInfo(
    appointmentCode: 'AT-311026',
    ticket: 'A-023',
    stage: 'Khám bác sĩ',
    room: 'Phòng khám 02',
    currentNumber: 18,
    patientNumber: 23,
    peopleAhead: 5,
    waitMinutes: 25,
    progress: .72,
  );

  bool authenticated = false;
  bool busy = false;
  bool queueLoading = false;

  Appointment? get nextAppointment {
    final upcoming =
        appointments
            .where(
              (item) =>
                  !item.date.isBefore(
                    DateTime(
                      DateTime.now().year,
                      DateTime.now().month,
                      DateTime.now().day,
                    ),
                  ) &&
                  item.code != queue.appointmentCode &&
                  item.canCancel,
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  int get unreadCount => notices.where((notice) => notice.unread).length;
  int get unpaidCount => invoices
      .where((invoice) => invoice.status == InvoiceStatus.unpaid)
      .length;
  int get outstanding => invoices
      .where((invoice) => invoice.status == InvoiceStatus.unpaid)
      .fold(0, (sum, invoice) => sum + invoice.remaining);

  Future<bool> login(String identity, String password) async {
    if (identity.trim().isEmpty || password.length < 4) return false;
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 650));
    authenticated = true;
    busy = false;
    notifyListeners();
    return true;
  }

  void logout() {
    authenticated = false;
    notifyListeners();
  }

  void cancelAppointment(Appointment appointment) {
    appointment.status = AppointmentStatus.cancelled;
    notifyListeners();
  }

  void rescheduleAppointment(
    Appointment appointment,
    DateTime date,
    String time,
  ) {
    appointment.date = date;
    appointment.time = time;
    notifyListeners();
  }

  void readNotice(Notice notice) {
    notice.unread = false;
    notifyListeners();
  }

  void readAllNotices() {
    for (final notice in notices) {
      notice.unread = false;
    }
    notifyListeners();
  }

  Future<void> refreshQueue() async {
    if (queueLoading) return;
    queueLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 750));
    queue.lastUpdated = 'vừa xong';
    queueLoading = false;
    notifyListeners();
  }

  Future<void> saveProfile(
    String name,
    String phone,
    DateTime birthday,
    String address,
  ) async {
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 550));
    patient.name = name.trim();
    patient.phone = phone.trim();
    patient.dateOfBirth = birthday;
    patient.address = address.trim();
    busy = false;
    notifyListeners();
  }

  Future<void> pay(Invoice invoice, String method) async {
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 850));
    invoice.paid = invoice.total;
    invoice.status = InvoiceStatus.paid;
    invoice.paidAt = DateTime.now();
    invoice.paymentMethod = method;
    invoice.transactionCode =
        'AT-MOCK-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    notices.insert(
      0,
      Notice(
        NoticeType.payment,
        'Thanh toán mô phỏng thành công',
        'Hóa đơn ${invoice.code} đã được cập nhật trong bản demo.',
        'Vừa xong',
      ),
    );
    busy = false;
    notifyListeners();
  }
}
