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
    this.updates,
  });
  final InvoiceDetailViewModel vm;
  final VoidCallback? onHome;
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
                    Text(
                      'Lịch khám liên quan: ${item.appointmentId ?? '—'}',
                      style: AppText.small,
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
                        '${line.description} × ${line.quantity}',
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
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thông tin thanh toán',
                      style: AppText.cardTitle,
                    ),
                    InfoPair(
                      'Hạn thanh toán',
                      item.dueAt == null ? '—' : formatDate(item.dueAt!),
                    ),
                    InfoPair('Phương thức', item.paymentMethod ?? '—'),
                    InfoPair('Mã giao dịch', item.transactionCode ?? '—'),
                    if (item.paidAt != null)
                      InfoPair(
                        'Đã thanh toán',
                        '${formatDate(item.paidAt!)} · ${formatTime(item.paidAt!)}',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              AppButton(
                'Thanh toán ngay',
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
                'Thanh toán trực tuyến đang được hoàn thiện. Bạn có thể mở bản xem trước phương thức.',
                textAlign: TextAlign.center,
                style: AppText.small,
              ),
            ],
          ],
        ),
      );
    },
  );
}
