import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../../../core/widgets/flow_page.dart';
import '../viewmodels/billing_view_model.dart';
import 'billing_screens.dart';
import '../../../core/widgets/auto_refresh.dart';

class InvoiceDetailScreen extends StatefulWidget {
  const InvoiceDetailScreen({
    super.key,
    required this.vm,
    this.onHome,
    this.onVisit,
    this.updates,
  });
  final InvoiceDetailViewModel vm;
  final VoidCallback? onHome;
  final ValueChanged<String>? onVisit;
  final Listenable? updates;
  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  @override
  void initState() {
    super.initState();
    widget.vm.load();
  }

  @override
  void dispose() {
    widget.vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.vm,
    builder: (context, _) {
      final item = widget.vm.item;
      final presentation = InvoicePresentation(data: item);
      return AutoRefresh(
        changes: widget.updates,
        onRefresh: () => widget.vm.load(background: true),
        child: FlowPage(
          title: 'Chi tiết hóa đơn',
          onRefresh: widget.vm.load,
          actions: [
            IconButton(
              onPressed: widget.vm.load,
              tooltip: 'Làm mới hóa đơn',
              icon: const Icon(Icons.refresh),
            ),
          ],
          children: [
            if (widget.vm.loading)
              const SkeletonList()
            else if (widget.vm.error != null)
              ErrorCard(widget.vm.error!, onRetry: widget.vm.load)
            else if (item != null) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill(item.status.label, tone: presentation.tone),
                    const SizedBox(height: 13),
                    Text(presentation.amountLabel, style: AppText.pageTitle),
                    const SizedBox(height: 4),
                    Text(
                      '${item.code} · Tạo ${formatDate(item.createdAt)}',
                      style: AppText.small,
                    ),
                    const SizedBox(height: 8),
                    Text(item.description, style: AppText.small),
                    if (item.appointmentId != null && widget.onVisit != null)
                      TextButton.icon(
                        onPressed: () => widget.onVisit!(item.appointmentId!),
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Xem lịch khám liên quan'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Chi tiết chi phí', style: AppText.cardTitle),
                    const SizedBox(height: 8),
                    for (final line in item.lines)
                      InfoPair(
                        line.quantity == 1
                            ? line.displayName
                            : '${line.displayName} × ${line.quantity}',
                        formatMoney(line.amount),
                      ),
                    const Divider(height: 14, color: AppColors.border),
                    InfoPair('Tổng tiền', formatMoney(item.total)),
                    InfoPair('Đã thanh toán', formatMoney(item.paid)),
                    InfoPair('Còn phải thanh toán', formatMoney(item.balance)),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              if (item.paymentMethod != null ||
                  item.paidAt != null ||
                  item.transactionCode != null ||
                  (item.dueAt != null && item.canPreviewPayment))
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Thông tin thanh toán',
                        style: AppText.cardTitle,
                      ),
                      if (item.dueAt != null && item.canPreviewPayment)
                        InfoPair('Hạn thanh toán', formatDate(item.dueAt!)),
                      if (item.paymentMethod != null)
                        InfoPair('Phương thức', switch (item.paymentMethod) {
                          'CASH' => 'Tiền mặt',
                          'BANK_TRANSFER' => 'Chuyển khoản',
                          'CARD' => 'Thẻ',
                          _ => 'Phương thức khác',
                        }),
                      if (item.transactionCode?.isNotEmpty == true)
                        InfoPair('Mã giao dịch', item.transactionCode!),
                      if (item.paidAt != null)
                        InfoPair(
                          'Đã thanh toán',
                          '${formatDate(item.paidAt!)} · ${formatTime(item.paidAt!)}',
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              if (item.canPreviewPayment) ...[
                AppButton(
                  'Xem phương thức thanh toán',
                  onPressed: item.canPreviewPayment
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => PaymentScreen(
                              invoice: presentation,
                              onHome: widget.onHome,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bản xem trước. Vui lòng thanh toán tại quầy.',
                  textAlign: TextAlign.center,
                  style: AppText.small,
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}
