import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../models/invoice.dart';
import '../viewmodels/billing_view_model.dart';
import 'billing_screens.dart';

class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({
    super.key,
    required this.vm,
    required this.onInvoice,
    required this.onNotifications,
    this.unreadCount = 0,
  });
  final BillingViewModel vm;
  final ValueChanged<InvoicePresentation> onInvoice;
  final VoidCallback onNotifications;
  final int unreadCount;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: vm,
    builder: (context, _) => AppRefreshIndicator(
      onRefresh: () => Future.wait([vm.load(), vm.loadSummary()]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
        children: [
          PageHeading(
            'Hóa đơn',
            subtitle: 'Theo dõi và thanh toán chi phí khám',
            actions: [
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: onNotifications,
                badge: unreadCount,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Panel(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vm.unpaidCount ?? '—'} hóa đơn chưa thanh toán',
                        style: AppText.small,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        vm.outstandingTotal == null
                            ? '—'
                            : formatMoney(vm.outstandingTotal!),
                        style: AppText.pageTitle,
                      ),
                      const Text(
                        'Tổng còn phải thanh toán',
                        style: AppText.small,
                      ),
                      if (vm.summaryLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  ),
                ),
                const IconTile(Icons.receipt_long_outlined, size: 44),
              ],
            ),
          ),
          if (vm.summaryError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ErrorCard(vm.summaryError!, onRetry: vm.loadSummary),
            ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final status in <InvoiceStatus?>[
                  null,
                  ...InvoiceStatus.values.where(
                    (value) => value != InvoiceStatus.unknown,
                  ),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status?.label ?? 'Tất cả'),
                      selected: vm.status == status?.apiValue,
                      onSelected: (_) => vm.selectStatus(status?.apiValue),
                      selectedColor: AppColors.blue,
                      backgroundColor: AppColors.blueSoft,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: vm.status == status?.apiValue
                            ? Colors.white
                            : AppColors.blue,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          if (vm.loading)
            const SkeletonList()
          else ...[
            for (final invoice in vm.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InvoiceTile(
                  invoice: InvoicePresentation(data: invoice),
                  onTap: () => onInvoice(InvoicePresentation(data: invoice)),
                ),
              ),
            if (vm.error != null)
              ErrorCard(
                vm.error!,
                onRetry: () =>
                    vm.load(more: vm.items.isNotEmpty && vm.cursor != null),
              )
            else if (vm.items.isEmpty)
              const EmptyMessage(
                'Không có hóa đơn',
                'Bạn chưa có hóa đơn nào ở trạng thái này.',
                icon: Icons.receipt_long_outlined,
              ),
            if (vm.cursor != null && vm.error == null)
              AppButton(
                'Xem thêm',
                secondary: true,
                loading: vm.loadingMore,
                onPressed: () => vm.load(more: true),
              ),
          ],
        ],
      ),
    ),
  );
}
