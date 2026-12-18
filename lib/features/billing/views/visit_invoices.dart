import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../models/invoice.dart';

/// Receipts for the selected appointment, ordered by issue date.
class VisitInvoices extends StatelessWidget {
  const VisitInvoices({super.key, required this.items});
  final List<Invoice> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Hóa đơn'),
        for (final (index, bill) in items.indexed) ...[
          if (index > 0) const SizedBox(height: 12),
          _receipt(bill),
        ],
      ],
    );
  }

  Widget _receipt(Invoice bill) {
    final paid = bill.status == InvoiceStatus.paid;
    final cancelled = bill.status == InvoiceStatus.cancelled;
    final lab =
        bill.type != 'BASE' &&
        bill.lines.any((l) => l.source == 'PERFORMED_SERVICE');
    final method = switch (bill.paymentMethod) {
      'CASH' => 'Tiền mặt',
      'MANUAL_BANK_TRANSFER' || 'BANK_TRANSFER' => 'Chuyển khoản',
      'VNPAY' => 'VNPAY',
      'CARD' => 'Thẻ',
      _ => null,
    };
    String money(int amount) => bill.currency == 'VND'
        ? formatMoney(amount)
        : '$amount ${bill.currency}';
    String stamp(DateTime time) =>
        '${formatTime(clinicTime(time))} · ${formatDate(clinicTime(time))}';
    return Panel(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                bill.type == 'BASE'
                    ? 'Khám bệnh'
                    : lab
                    ? 'Cận lâm sàng'
                    : 'Dịch vụ khám',
                style: AppText.cardTitle,
              ),
              StatusPill(
                bill.status.label,
                tone: paid
                    ? 'success'
                    : cancelled
                    ? 'muted'
                    : 'warning',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Ngày lập · ${stamp(bill.createdAt)}', style: AppText.small),
          if (bill.lines.isNotEmpty)
            const Divider(height: 22, color: AppColors.border),
          for (final line in bill.lines)
            _pair(
              line.quantity == 1
                  ? line.displayName
                  : '${line.displayName} · ${line.quantity} × ${money(line.unitAmount)}',
              money(line.amount),
            ),
          const Divider(height: 22, color: AppColors.border),
          _pair('Tổng cộng', money(bill.total), emphasis: true),
          if (bill.paid > 0 && bill.paid != bill.total)
            _pair('Đã trả', money(bill.paid)),
          if (bill.balance > 0 && !paid && !cancelled)
            _pair('Còn lại', money(bill.balance)),
          if (method != null) _pair('Phương thức', method),
          if (bill.paidAt != null) _pair('Thanh toán lúc', stamp(bill.paidAt!)),
          if (bill.dueAt != null && bill.canPreviewPayment)
            _pair('Hạn thanh toán', stamp(bill.dueAt!)),
          if (bill.transactionCode?.trim().isNotEmpty == true)
            _pair('Mã giao dịch', bill.transactionCode!),
        ],
      ),
    );
  }

  Widget _pair(String label, String value, {bool emphasis = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: LayoutBuilder(
      builder: (context, size) {
        final name = Text(
          label,
          style: emphasis ? AppText.cardTitle : AppText.body,
        );
        final amount = Text(
          value,
          textAlign: TextAlign.end,
          style: emphasis
              ? AppText.section.copyWith(color: AppColors.blue)
              : AppText.label,
        );
        if (size.maxWidth < MediaQuery.textScalerOf(context).scale(14) * 19) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              name,
              const SizedBox(height: 3),
              Align(alignment: Alignment.centerRight, child: amount),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: name),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: size.maxWidth * .54),
              child: amount,
            ),
          ],
        );
      },
    ),
  );
}
