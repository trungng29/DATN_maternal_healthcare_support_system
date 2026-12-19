import '../../../core/network/json_response.dart';

enum InvoiceStatus {
  open('OPEN', 'Chưa thanh toán'),
  pending('PAYMENT_PENDING_VERIFICATION', 'Chờ xác minh'),
  paid('PAID', 'Đã thanh toán'),
  creditApproved('CREDIT_APPROVED', 'Đã duyệt công nợ'),
  outstanding('OUTSTANDING', 'Còn công nợ'),
  cancelled('CANCELLED', 'Đã hủy'),
  unknown('', 'Đang cập nhật');

  const InvoiceStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;
  static InvoiceStatus parse(String value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => unknown,
  );
}

class InvoiceLine {
  const InvoiceLine({
    this.source = '',
    required this.description,
    required this.quantity,
    required this.unitAmount,
    required this.amount,
  });
  final String description, source;
  bool get isSurcharge => description.startsWith('Doctor rank surcharge');
  String get displayName =>
      isSurcharge ? 'Phụ phí bác sĩ theo yêu cầu' : description;
  final int quantity;
  final int unitAmount;
  final int amount;
  factory InvoiceLine.fromJson(Map<String, dynamic> json) => InvoiceLine(
    source: json['source'] as String? ?? '',
    description: json['descriptionSnapshot'] as String,
    quantity: json['quantity'] as int,
    unitAmount: json['unitAmountMinor'] as int,
    amount: json['lineAmountMinor'] as int,
  );
}

class Invoice {
  const Invoice({
    required this.id,
    required this.code,
    required this.patientId,
    required this.status,
    required this.currency,
    required this.total,
    required this.paid,
    required this.balance,
    required this.version,
    required this.createdAt,
    required this.lines,
    this.appointmentId,
    this.type,
    this.encounterId,
    this.dueAt,
    this.paidAt,
    this.paymentMethod,
    this.transactionCode,
  });
  final String id;
  final String code;
  final String patientId;
  final String? appointmentId;
  final String? type, encounterId;
  final InvoiceStatus status;
  final String currency;
  final int total;
  final int paid;
  final int balance;
  final int version;
  final DateTime createdAt;
  final DateTime? dueAt;
  final DateTime? paidAt;
  final String? paymentMethod;
  final String? transactionCode;
  final List<InvoiceLine> lines;
  String get description {
    final services = lines.where((line) => !line.isSurcharge).toList();
    if (services.isEmpty) return 'Chi phí khám';
    if (services.length == 1) return services.single.displayName;
    final label = services.every((line) => line.source == 'PERFORMED_SERVICE')
        ? 'Cận lâm sàng'
        : 'Chi phí khám';
    return '$label · ${services.length} dịch vụ';
  }

  bool get canPreviewPayment =>
      status != InvoiceStatus.cancelled &&
      status != InvoiceStatus.paid &&
      balance > 0;
  factory Invoice.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'] == null
        ? null
        : jsonObject(json['payment']);
    return Invoice(
      id: json['id'] as String,
      code: json['invoiceNumber'] as String,
      patientId: json['patientId'] as String,
      appointmentId: json['appointmentId'] as String?,
      type: json['type'] as String?,
      encounterId: json['encounterId'] as String?,
      status: InvoiceStatus.parse(json['status'] as String),
      currency: json['currency'] as String,
      total: json['totalMinor'] as int,
      paid: json['paidMinor'] as int,
      balance: json['balanceMinor'] as int,
      version: json['version'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      dueAt: json['dueAt'] == null
          ? null
          : DateTime.parse(json['dueAt'] as String).toLocal(),
      paidAt: json['paidAt'] == null
          ? null
          : DateTime.parse(json['paidAt'] as String).toLocal(),
      lines: (json['lines'] as List? ?? [])
          .map((line) => InvoiceLine.fromJson(jsonObject(line)))
          .toList(),
      paymentMethod: payment?['method'] as String?,
      transactionCode: payment?['reference'] as String?,
    );
  }
}
