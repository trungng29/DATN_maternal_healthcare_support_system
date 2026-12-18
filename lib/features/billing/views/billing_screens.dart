import '../models/invoice.dart';
import '../../../models.dart';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/placeholder_screens.dart';

enum InvoicePreviewStatus { unpaid, paid, cancelled }

/// No patient, ID, balance or transaction is fabricated for these layouts.
class InvoicePresentation {
  const InvoicePresentation({this.status, this.data, this.id});
  final Invoice? data;
  final String? id;
  String? get invoiceId => data?.id ?? id;
  String get amountLabel => data == null
      ? '—'
      : formatMoney(
          data!.status == InvoiceStatus.paid ? data!.total : data!.balance,
        );
  final InvoicePreviewStatus? status;
  String get statusLabel =>
      data?.status.label ??
      switch (status) {
        InvoicePreviewStatus.unpaid => 'Chưa thanh toán',
        InvoicePreviewStatus.paid => 'Đã thanh toán',
        InvoicePreviewStatus.cancelled => 'Đã hủy',
        null => 'Chờ dữ liệu',
      };
  String get tone => data == null
      ? _previewTone
      : switch (data!.status) {
          InvoiceStatus.paid => 'success',
          InvoiceStatus.cancelled => 'danger',
          InvoiceStatus.open ||
          InvoiceStatus.outstanding ||
          InvoiceStatus.pending => 'warning',
          _ => 'info',
        };
  String get _previewTone => switch (status) {
    InvoicePreviewStatus.unpaid => 'warning',
    InvoicePreviewStatus.paid => 'success',
    InvoicePreviewStatus.cancelled => 'danger',
    null => 'info',
  };
}

class InvoiceTile extends StatelessWidget {
  const InvoiceTile({
    super.key,
    this.invoice = const InvoicePresentation(),
    required this.onTap,
  });
  final InvoicePresentation invoice;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            invoice.data?.code ?? 'Hóa đơn · bản xem trước',
            style: AppText.cardTitle,
          ),
          const SizedBox(height: 8),
          StatusPill(invoice.statusLabel, tone: invoice.tone),
          const SizedBox(height: 14),
          Text(invoice.amountLabel, style: AppText.pageTitle),
          Text(
            invoice.data?.description ?? 'Số tiền chờ cập nhật',
            style: AppText.small,
          ),
          const Divider(height: 23, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.data == null
                      ? 'Ngày tạo — · Hạn thanh toán —'
                      : 'Tạo ${formatDate(invoice.data!.createdAt)}${invoice.data!.dueAt == null ? '' : ' · Hạn ${formatDate(invoice.data!.dueAt!)}'}',
                  style: AppText.small,
                ),
              ),
              Icon(Icons.chevron_right, size: 17, color: AppColors.muted),
            ],
          ),
        ],
      ),
    ),
  );
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    this.invoice = const InvoicePresentation(),
    this.onHome,
  });
  final InvoicePresentation invoice;
  final VoidCallback? onHome;
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  int method = 0;
  static const methods = <(IconData, String, String)>[
    (
      Icons.credit_card_outlined,
      'Thẻ ngân hàng',
      'Visa / Mastercard · bản xem trước',
    ),
    (
      Icons.swap_horiz_outlined,
      'Chuyển khoản',
      'Ngân hàng liên kết · bản xem trước',
    ),
    (
      Icons.account_balance_wallet_outlined,
      'Ví điện tử',
      'Ví điện tử · bản xem trước',
    ),
  ];
  void preview(bool success) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PaymentResultScreen(
        invoice: widget.invoice,
        method: methods[method].$2,
        success: success,
        onHome: widget.onHome,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => FlowPage(
    title: 'Thanh toán',
    subtitle: 'Bản xem trước',
    children: [
      const FeaturePlaceholder(
        'Thanh toán trực tuyến đang được hoàn thiện. Việc chọn phương thức và xem bố cục kết quả không tạo giao dịch.',
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF126BC8), Color(0xFF07458E)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Số tiền cần thanh toán',
              style: TextStyle(color: Colors.white, fontSize: 11),
            ),
            SizedBox(height: 5),
            Text(
              widget.invoice.amountLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 7),
            Text(
              widget.invoice.data?.code ?? 'Mã hóa đơn —',
              style: TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      ),
      const SectionHeading('Chọn phương thức thanh toán'),
      for (var index = 0; index < methods.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => setState(() => method = index),
            borderRadius: BorderRadius.circular(18),
            child: Panel(
              color: method == index ? AppColors.blueSoft : Colors.white,
              borderColor: method == index ? AppColors.blue : AppColors.border,
              child: Row(
                children: [
                  IconTile(methods[index].$1),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(methods[index].$2, style: AppText.cardTitle),
                        Text(methods[index].$3, style: AppText.small),
                      ],
                    ),
                  ),
                  Icon(
                    method == index
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: AppColors.blue,
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 12),
      const Panel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, color: AppColors.blue),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Thanh toán an toàn\nPhương thức khả dụng sẽ được cập nhật khi thanh toán sẵn sàng.',
                style: AppText.small,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      const AppButton('Xác nhận thanh toán', onPressed: null),
      const SizedBox(height: 8),
      ExpansionTile(
        title: const Text('Xem trước kết quả', style: AppText.cardTitle),
        children: [
          TextButton(
            onPressed: () => preview(true),
            child: const Text('Xem trước thành công'),
          ),
          TextButton(
            onPressed: () => preview(false),
            child: const Text('Xem trước chưa hoàn tất'),
          ),
        ],
      ),
    ],
  );
}

class PaymentResultScreen extends StatelessWidget {
  const PaymentResultScreen({
    super.key,
    required this.invoice,
    required this.method,
    required this.success,
    this.onHome,
  });
  final InvoicePresentation invoice;
  final String method;
  final bool success;
  final VoidCallback? onHome;
  @override
  Widget build(BuildContext context) => FlowPage(
    title: 'Kết quả thanh toán',
    subtitle: 'Bản xem trước',
    children: [
      const FeaturePlaceholder(
        'Đây chỉ là bố cục kết quả để xem trước. Chưa có giao dịch được thực hiện và chưa thay đổi trạng thái hóa đơn.',
      ),
      const SizedBox(height: 26),
      Center(
        child: CircleAvatar(
          radius: 37,
          backgroundColor: success ? AppColors.greenSoft : AppColors.blueSoft,
          child: Icon(
            success ? Icons.check : Icons.close,
            size: 38,
            color: success ? AppColors.green : AppColors.attention,
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        success
            ? 'Thanh toán thành công · xem trước'
            : 'Thanh toán chưa hoàn tất · xem trước',
        style: AppText.pageTitle,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 23),
      Panel(
        child: Column(
          children: [
            const InfoPair('Mã hóa đơn', '—'),
            const InfoPair('Số tiền', '—'),
            InfoPair('Phương thức', method),
            const InfoPair('Mã giao dịch', '—'),
          ],
        ),
      ),
      const SizedBox(height: 23),
      if (!success) ...[
        AppButton('Thử lại', onPressed: () => Navigator.pop(context)),
        const SizedBox(height: 9),
        AppButton(
          'Chọn phương thức khác',
          secondary: true,
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 9),
      ],
      AppButton(
        'Về hóa đơn',
        secondary: !success,
        onPressed: () => Navigator.popUntil(
          context,
          (route) => route.isFirst || route.settings.name == '/invoice-preview',
        ),
      ),
      const SizedBox(height: 9),
      if (onHome != null)
        AppButton(
          'Về trang chủ',
          secondary: true,
          onPressed: () {
            Navigator.popUntil(context, (route) => route.isFirst);
            onHome?.call();
          },
        ),
    ],
  );
}

// Compatibility for older integrations/tests. Real invoices use InvoicePresentation.
typedef InvoicePlaceholder = InvoicePresentation;
