import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onTab,
    required this.onAppointment,
    required this.onInvoice,
    required this.onNotifications,
  });
  final AppStore store;
  final ValueChanged<int> onTab;
  final ValueChanged<Appointment> onAppointment;
  final ValueChanged<Invoice> onInvoice;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final next = store.nextAppointment;
    final unpaid = store.invoices
        .where((item) => item.status == InvoiceStatus.unpaid)
        .firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chào buổi sáng',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    store.patient.name,
                    style: AppText.pageTitle.copyWith(fontSize: 25),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => onTab(4),
              borderRadius: BorderRadius.circular(50),
              child: CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFF9AD5EA),
                child: Text(
                  store.patient.initials,
                  style: AppText.cardTitle.copyWith(fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconAction(
              Icons.notifications_none,
              label: 'Mở thông báo',
              onPressed: onNotifications,
              badge: store.unreadCount,
            ),
          ],
        ),
        SectionHeading(
          'Lịch khám gần nhất',
          action: 'Xem tất cả',
          onAction: () => onTab(1),
        ),
        if (next == null)
          EmptyMessage(
            'Bạn chưa có lịch khám sắp tới',
            'Lịch hẹn mới sẽ xuất hiện tại đây.',
            icon: Icons.calendar_month_outlined,
            action: 'Xem lịch khám',
            onAction: () => onTab(1),
          )
        else
          GestureDetector(
            onTap: () => onAppointment(next),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF126BC8), Color(0xFF07458E)],
                ),
                borderRadius: BorderRadius.circular(19),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x30075CB9),
                    blurRadius: 28,
                    offset: Offset(0, 13),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(19),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LỊCH HẸN TIẾP THEO',
                    style: TextStyle(
                      color: Color(0xFFD8EBFF),
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    next.service,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _heroMeta(
                    Icons.calendar_month_outlined,
                    '${formatDate(next.date)} · ${next.time}',
                  ),
                  const SizedBox(height: 6),
                  _heroMeta(Icons.medical_services_outlined, next.doctor),
                  const SizedBox(height: 6),
                  _heroMeta(
                    Icons.business_outlined,
                    '${next.location} · ${next.room}',
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.circle, size: 8, color: Colors.white),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          next.statusLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Xem chi tiết',
                          style: TextStyle(
                            color: AppColors.blue,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        SectionHeading(
          'Hàng đợi hiện tại',
          action: 'Chi tiết',
          onAction: () => onTab(2),
        ),
        QueueCard(store.queue, compact: true, onTap: () => onTab(2)),
        SectionHeading(
          'Hóa đơn cần thanh toán',
          action: 'Xem tất cả',
          onAction: () => onTab(3),
        ),
        if (unpaid == null)
          const EmptyMessage(
            'Không có hóa đơn cần thanh toán',
            'Các hóa đơn mới sẽ được hiển thị tại đây.',
            icon: Icons.receipt_long_outlined,
          )
        else
          InvoiceTile(unpaid, onTap: () => onInvoice(unpaid)),
        const SectionHeading('Truy cập nhanh'),
        Row(
          children: [
            Expanded(
              child: _quickAction(
                Icons.calendar_month_outlined,
                'Lịch khám',
                () => onTab(1),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _quickAction(
                Icons.format_list_numbered_outlined,
                'Hàng đợi',
                () => onTab(2),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _quickAction(
                Icons.receipt_long_outlined,
                'Hóa đơn',
                () => onTab(3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _heroMeta(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 15, color: const Color(0xFFE7F3FF)),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: Color(0xFFE7F3FF), fontSize: 11),
        ),
      ),
    ],
  );
  Widget _quickAction(IconData icon, String text, VoidCallback action) =>
      InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(15),
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: Column(
            children: [
              Icon(icon, color: AppColors.blue, size: 22),
              const SizedBox(height: 6),
              Text(text, style: AppText.label, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class AppointmentTile extends StatelessWidget {
  const AppointmentTile(this.item, {super.key, required this.onTap});
  final Appointment item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Panel(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.date.day.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                Text(
                  'TH${item.date.month}',
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.service, style: AppText.cardTitle),
                const SizedBox(height: 4),
                Text(
                  '${item.time} · ${item.doctor}',
                  style: AppText.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${item.location} · ${item.room}',
                  style: AppText.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 7),
                StatusPill(item.statusLabel, tone: appointmentTone(item)),
              ],
            ),
          ),
          const SizedBox(width: 3),
          const Icon(Icons.chevron_right, color: AppColors.muted, size: 18),
        ],
      ),
    ),
  );
}

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({
    super.key,
    required this.store,
    required this.onAppointment,
    required this.onNotifications,
  });
  final AppStore store;
  final ValueChanged<Appointment> onAppointment;
  final VoidCallback onNotifications;
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int filter = 0;
  static const labels = ['Tất cả', 'Sắp tới', 'Đã hoàn thành', 'Đã hủy'];
  @override
  Widget build(BuildContext context) {
    final visible =
        widget.store.appointments
            .where(
              (item) => switch (filter) {
                1 => item.canCancel,
                2 => item.status == AppointmentStatus.completed,
                3 => item.status == AppointmentStatus.cancelled,
                _ => true,
              },
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      children: [
        PageHeading(
          'Lịch khám',
          subtitle: 'Theo dõi các lịch hẹn của bạn',
          actions: [
            IconAction(
              Icons.notifications_none,
              label: 'Mở thông báo',
              onPressed: widget.onNotifications,
              badge: widget.store.unreadCount,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
              labels.length,
              (index) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(labels[index]),
                  selected: filter == index,
                  onSelected: (_) => setState(() => filter = index),
                  selectedColor: AppColors.blue,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: filter == index ? Colors.white : AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: filter == index ? AppColors.blue : AppColors.border,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          EmptyMessage(
            switch (filter) {
              1 => 'Bạn không có lịch khám sắp tới',
              2 => 'Chưa có lịch khám đã hoàn thành',
              3 => 'Chưa có lịch khám đã hủy',
              _ => 'Bạn chưa có lịch khám nào',
            },
            'Các lịch khám phù hợp sẽ xuất hiện tại đây.',
            icon: Icons.calendar_month_outlined,
          )
        else
          ...visible.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppointmentTile(
                item,
                onTap: () => widget.onAppointment(item),
              ),
            ),
          ),
      ],
    );
  }
}

class QueueCard extends StatelessWidget {
  const QueueCard(this.queue, {super.key, this.compact = false, this.onTap});
  final QueueInfo queue;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: Color(0xFFE3F2FC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LƯỢT KHÁM · DỮ LIỆU MINH HỌA',
                      style: TextStyle(
                        color: AppColors.blue,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      queue.ticket,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppColors.blue,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      '${queue.stage} · ${queue.room}',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              const StatusPill('Đang chờ', tone: 'success'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Đang phục vụ', style: AppText.small),
                        Text(
                          '${queue.currentNumber}',
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${queue.patientNumber}',
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const Text('Số của bạn', style: AppText.small),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  const Expanded(
                    child: Text('Tiến độ lượt khám', style: AppText.small),
                  ),
                  Text(
                    '${(queue.progress * 100).round()}%',
                    style: AppText.label,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: queue.progress,
                  minHeight: 8,
                  backgroundColor: AppColors.blueSoft,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 9,
                runSpacing: 5,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: 15,
                        color: AppColors.blue,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Cập nhật ${queue.lastUpdated}',
                        style: AppText.small,
                      ),
                    ],
                  ),
                  Text(
                    'Dự kiến ${queue.waitMinutes} phút',
                    style: AppText.label,
                  ),
                ],
              ),
              if (compact) ...[
                const SizedBox(height: 15),
                AppButton(
                  'Theo dõi hàng đợi',
                  onPressed: onTap,
                  secondary: true,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class QueueScreen extends StatefulWidget {
  const QueueScreen({
    super.key,
    required this.store,
    required this.onAppointments,
    required this.onNotifications,
  });
  final AppStore store;
  final VoidCallback onAppointments;
  final VoidCallback onNotifications;
  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  void showHelp() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Theo dõi hàng đợi', style: AppText.pageTitle),
            const SizedBox(height: 12),
            const Text(
              'Thông tin hàng đợi được cập nhật bởi phòng khám. Bạn không cần tự chuyển trạng thái. Hãy đến phòng khám trước giờ hẹn 15 phút và theo dõi số lượt trên màn hình.',
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            AppButton('Đã hiểu', onPressed: () => Navigator.pop(context)),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final queue = widget.store.queue;
    final appointment = widget.store.appointments
        .where((item) => item.code == queue.appointmentCode)
        .firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      children: [
        PageHeading(
          'Hàng đợi của tôi',
          subtitle: 'Thông tin cập nhật theo lượt khám',
          actions: [
            IconAction(
              Icons.notifications_none,
              label: 'Mở thông báo',
              onPressed: widget.onNotifications,
              badge: widget.store.unreadCount,
            ),
            const SizedBox(width: 7),
            IconAction(
              Icons.refresh,
              label: 'Cập nhật trạng thái',
              onPressed: () async {
                await widget.store.refreshQueue();
                if (context.mounted) {
                  showAppMessage(context, 'Hàng đợi đã được cập nhật');
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 11),
        Panel(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              const IconTile(Icons.calendar_month_outlined, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Theo dõi theo lịch khám', style: AppText.label),
                    Text(
                      appointment == null
                          ? queue.appointmentCode
                          : '${formatDate(appointment.date)} · ${appointment.service}',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (widget.store.queueLoading)
          const SkeletonList(count: 1)
        else
          QueueCard(queue),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Hành trình lượt khám', style: AppText.section),
                  ),
                  TextButton(
                    onPressed: showHelp,
                    child: const Text(
                      'Hướng dẫn',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...const [
                ('Đã check-in', 'Bạn đã có mặt tại phòng khám', true, false),
                ('Đang chờ', 'Còn khoảng 5 người phía trước', false, true),
                ('Đã được gọi', 'Sẵn sàng vào phòng khám', false, false),
                ('Đang khám', 'Bác sĩ đang tiếp nhận bạn', false, false),
                ('Hoàn tất', 'Lượt khám đã kết thúc', false, false),
              ].map(
                (step) => _timelineStep(
                  step.$1,
                  step.$2,
                  done: step.$3,
                  current: step.$4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _timelineStep(
    String title,
    String subtitle, {
    required bool done,
    required bool current,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 23,
          height: 23,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done || current ? AppColors.blue : AppColors.blueSoft,
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : current
              ? const Icon(Icons.circle, size: 8, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.label),
              Text(subtitle, style: AppText.small),
            ],
          ),
        ),
      ],
    ),
  );
}

class InvoiceTile extends StatelessWidget {
  const InvoiceTile(this.item, {super.key, required this.onTap});
  final Invoice item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.code, style: AppText.cardTitle),
                    const SizedBox(height: 3),
                    Text(item.description, style: AppText.small),
                  ],
                ),
              ),
              StatusPill(item.statusLabel, tone: invoiceTone(item)),
            ],
          ),
          const SizedBox(height: 14),
          if (item.status == InvoiceStatus.cancelled)
            const Text(
              'Hóa đơn đã hủy',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.red,
              ),
            )
          else ...[
            Text(
              formatMoney(
                item.status == InvoiceStatus.paid ? item.total : item.remaining,
              ),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            Text(
              item.status == InvoiceStatus.paid
                  ? 'Tổng tiền · đã thanh toán'
                  : 'Còn phải thanh toán',
              style: AppText.small,
            ),
          ],
          const Divider(height: 23, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tạo ${formatDate(item.createdAt)} · Hạn ${formatDate(item.dueDate)}',
                  style: AppText.small,
                ),
              ),
              const Icon(Icons.chevron_right, size: 17, color: AppColors.muted),
            ],
          ),
        ],
      ),
    ),
  );
}

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({
    super.key,
    required this.store,
    required this.onInvoice,
    required this.onNotifications,
  });
  final AppStore store;
  final ValueChanged<Invoice> onInvoice;
  final VoidCallback onNotifications;
  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  int filter = 0;
  static const labels = [
    'Tất cả',
    'Chưa thanh toán',
    'Đã thanh toán',
    'Đã hủy',
  ];
  @override
  Widget build(BuildContext context) {
    final visible = widget.store.invoices
        .where(
          (item) => switch (filter) {
            1 => item.status == InvoiceStatus.unpaid,
            2 => item.status == InvoiceStatus.paid,
            3 => item.status == InvoiceStatus.cancelled,
            _ => true,
          },
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      children: [
        PageHeading(
          'Hóa đơn',
          subtitle: 'Theo dõi và thanh toán chi phí khám',
          actions: [
            IconAction(
              Icons.notifications_none,
              label: 'Mở thông báo',
              onPressed: widget.onNotifications,
              badge: widget.store.unreadCount,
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
                      '${widget.store.unpaidCount} hóa đơn chưa thanh toán',
                      style: AppText.small,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatMoney(widget.store.outstanding),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const Text(
                      'Tổng còn phải thanh toán',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              const IconTile(Icons.receipt_long_outlined, size: 44),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
              labels.length,
              (index) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(labels[index]),
                  selected: filter == index,
                  onSelected: (_) => setState(() => filter = index),
                  selectedColor: AppColors.blue,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: filter == index ? Colors.white : AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: filter == index ? AppColors.blue : AppColors.border,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 15),
        if (visible.isEmpty)
          const EmptyMessage(
            'Không có hóa đơn',
            'Bạn chưa có hóa đơn nào ở trạng thái này.',
            icon: Icons.receipt_long_outlined,
          )
        else
          ...visible.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InvoiceTile(item, onTap: () => widget.onInvoice(item)),
            ),
          ),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.onEdit,
    required this.onNotifications,
    required this.onLogout,
  });
  final AppStore store;
  final VoidCallback onEdit;
  final VoidCallback onNotifications;
  final VoidCallback onLogout;

  Future<void> confirmLogout(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Đăng xuất?', style: AppText.pageTitle),
              const SizedBox(height: 9),
              const Text(
                'Bạn sẽ quay lại màn hình đăng nhập demo.',
                style: AppText.body,
              ),
              const SizedBox(height: 22),
              AppButton(
                'Đăng xuất',
                danger: true,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
              const SizedBox(height: 9),
              AppButton(
                'Ở lại',
                secondary: true,
                onPressed: () => Navigator.pop(sheetContext, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) onLogout();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
    children: [
      PageHeading(
        'Cá nhân',
        subtitle: 'Quản lý thông tin và cài đặt',
        actions: [
          IconAction(
            Icons.notifications_none,
            label: 'Mở thông báo',
            onPressed: onNotifications,
            badge: store.unreadCount,
          ),
        ],
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: const Color(0xFF9AD5EA),
            child: Text(
              store.patient.initials,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.patient.name,
                  style: AppText.section.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  '${store.patient.email} · ${store.patient.phone}',
                  style: AppText.small,
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Hoàn thiện hồ sơ', style: AppText.small),
                ),
                Text(
                  '${store.patient.completion}%',
                  style: AppText.label.copyWith(color: AppColors.blue),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: store.patient.completion / 100,
                minHeight: 8,
                color: AppColors.blue,
                backgroundColor: AppColors.blueSoft,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Bổ sung người liên hệ khẩn cấp để hoàn thiện hồ sơ.',
              style: AppText.body,
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _menuRow(Icons.person_outline, 'Thông tin cá nhân', onEdit),
            _menuRow(
              Icons.phone_outlined,
              'Người liên hệ khẩn cấp',
              null,
              coming: true,
            ),
            _menuRow(Icons.notifications_none, 'Thông báo', onNotifications),
            _menuRow(
              Icons.shield_outlined,
              'Cài đặt và quyền riêng tư',
              null,
              coming: true,
            ),
            _menuRow(
              Icons.info_outline,
              'Điều khoản sử dụng',
              null,
              coming: true,
            ),
            _menuRow(
              Icons.logout,
              'Đăng xuất',
              () => confirmLogout(context),
              danger: true,
              last: true,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _menuRow(
    IconData icon,
    String label,
    VoidCallback? action, {
    bool coming = false,
    bool danger = false,
    bool last = false,
  }) => Column(
    children: [
      Semantics(
        button: action != null,
        child: InkWell(
          onTap: action,
          borderRadius: last
              ? const BorderRadius.vertical(bottom: Radius.circular(18))
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            child: Row(
              children: [
                IconTile(icon, danger: danger, size: 31),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.label.copyWith(
                      color: danger ? AppColors.red : AppColors.ink,
                    ),
                  ),
                ),
                if (coming)
                  const Text(
                    'Sắp ra mắt',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.muted,
                  ),
              ],
            ),
          ),
        ),
      ),
      if (!last) const Divider(height: 1, indent: 58, color: AppColors.border),
    ],
  );
}
