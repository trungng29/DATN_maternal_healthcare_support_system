import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';

class FlowPage extends StatelessWidget {
  const FlowPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.section.copyWith(fontSize: 17)),
          if (subtitle != null) Text(subtitle!, style: AppText.small),
        ],
      ),
      actions: actions,
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            children: children,
          ),
        ),
      ),
    ),
  );
}

class AppointmentDetailScreen extends StatelessWidget {
  const AppointmentDetailScreen({
    super.key,
    required this.store,
    required this.appointment,
  });
  final AppStore store;
  final Appointment appointment;

  Future<void> cancel(BuildContext context) async {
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
              const Text('Hủy lịch khám?', style: AppText.pageTitle),
              const SizedBox(height: 10),
              Text(
                'Bạn có chắc chắn muốn hủy lịch ${appointment.service} vào ${formatDate(appointment.date)} lúc ${appointment.time}?',
                style: AppText.body,
              ),
              const SizedBox(height: 22),
              AppButton(
                'Giữ lại',
                secondary: true,
                onPressed: () => Navigator.pop(sheetContext, false),
              ),
              const SizedBox(height: 9),
              AppButton(
                'Xác nhận hủy',
                danger: true,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      store.cancelAppointment(appointment);
      if (context.mounted) {
        showAppMessage(context, 'Lịch khám đã được hủy trong bản demo');
      }
    }
  }

  Future<void> reschedule(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: appointment.date.isAfter(DateTime.now())
          ? appointment.date
          : DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Chọn ngày khám mới',
    );
    if (picked == null || !context.mounted) return;
    final oldParts = appointment.time.split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(oldParts[0]),
        minute: int.parse(oldParts[1]),
      ),
      helpText: 'Chọn giờ khám mới',
    );
    if (time == null || !context.mounted) return;
    store.rescheduleAppointment(
      appointment,
      picked,
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
    );
    showAppMessage(
      context,
      'Đã đổi lịch trong bản demo. Phòng khám chưa xác nhận thay đổi này.',
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => FlowPage(
      title: 'Chi tiết lịch khám',
      children: [
        Panel(
          color: AppColors.blueSoft,
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusPill(
                    appointment.statusLabel,
                    tone: appointmentToneForDetail(appointment),
                  ),
                  const Spacer(),
                  Text(appointment.code, style: AppText.small),
                ],
              ),
              const SizedBox(height: 13),
              Text(appointment.service, style: AppText.pageTitle),
              const SizedBox(height: 5),
              Text(
                '${appointment.doctor} · ${appointment.specialty}',
                style: AppText.small,
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Panel(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              InfoPair(
                'Ngày khám',
                '${formatDate(appointment.date)} · ${appointment.time}',
              ),
              const Divider(height: 1, color: AppColors.border),
              InfoPair(
                'Địa điểm',
                '${appointment.location} · ${appointment.room}',
              ),
              const Divider(height: 1, color: AppColors.border),
              InfoPair('Bác sĩ', appointment.doctor),
              const Divider(height: 1, color: AppColors.border),
              InfoPair('Mã lịch khám', appointment.code),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Chuẩn bị trước buổi khám', style: AppText.cardTitle),
              const SizedBox(height: 8),
              Text(appointment.preparation, style: AppText.body),
            ],
          ),
        ),
        if (appointment.canCancel) ...[
          const SizedBox(height: 18),
          AppButton(
            'Đổi lịch khám',
            secondary: true,
            icon: Icons.calendar_month_outlined,
            onPressed: () => reschedule(context),
          ),
          const SizedBox(height: 9),
          AppButton(
            'Hủy lịch khám',
            danger: true,
            onPressed: () => cancel(context),
          ),
        ],
      ],
    ),
  );
}

String appointmentToneForDetail(Appointment item) => switch (item.status) {
  AppointmentStatus.confirmed => 'success',
  AppointmentStatus.waitingCheckIn => 'info',
  AppointmentStatus.completed => 'success',
  AppointmentStatus.cancelled => 'danger',
};

class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({
    super.key,
    required this.store,
    required this.invoice,
    this.onHome,
  });
  final AppStore store;
  final Invoice invoice;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => FlowPage(
      title: 'Chi tiết hóa đơn',
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusPill(
                    invoice.statusLabel,
                    tone: invoice.status == InvoiceStatus.unpaid
                        ? 'warning'
                        : invoice.status == InvoiceStatus.paid
                        ? 'success'
                        : 'danger',
                  ),
                  const Spacer(),
                  Text(invoice.code, style: AppText.small),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                invoice.status == InvoiceStatus.paid
                    ? formatMoney(invoice.total)
                    : invoice.status == InvoiceStatus.cancelled
                    ? 'Hóa đơn đã hủy'
                    : formatMoney(invoice.remaining),
                style: AppText.pageTitle,
              ),
              const SizedBox(height: 4),
              Text(
                '${invoice.description} · Tạo ngày ${formatDate(invoice.createdAt)}',
                style: AppText.small,
              ),
              const SizedBox(height: 8),
              Text(
                'Lịch khám liên quan: ${invoice.appointmentCode}',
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
              ...invoice.items.map(
                (line) => InfoPair(
                  '${line.name} × ${line.quantity}',
                  formatMoney(line.amount),
                ),
              ),
              const Divider(height: 14, color: AppColors.border),
              InfoPair('Tổng tiền', formatMoney(invoice.total)),
              InfoPair('Đã thanh toán', formatMoney(invoice.paid)),
              if (invoice.status != InvoiceStatus.cancelled)
                InfoPair('Còn phải thanh toán', formatMoney(invoice.remaining)),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Thông tin thanh toán', style: AppText.cardTitle),
              InfoPair('Hạn thanh toán', formatDate(invoice.dueDate)),
              if (invoice.paidAt != null)
                InfoPair(
                  'Đã thanh toán',
                  '${formatDate(invoice.paidAt!)} · ${invoice.paidAt!.hour.toString().padLeft(2, '0')}:${invoice.paidAt!.minute.toString().padLeft(2, '0')}',
                ),
              if (invoice.paymentMethod != null)
                InfoPair('Phương thức', invoice.paymentMethod!),
              if (invoice.transactionCode != null)
                InfoPair('Mã giao dịch mock', invoice.transactionCode!),
            ],
          ),
        ),
        if (invoice.status == InvoiceStatus.unpaid) ...[
          const SizedBox(height: 18),
          AppButton(
            'Thanh toán ngay',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PaymentScreen(
                  store: store,
                  invoice: invoice,
                  onHome: onHome,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.store,
    required this.invoice,
    this.onHome,
  });
  final AppStore store;
  final Invoice invoice;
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
      'Visa / Mastercard · mô phỏng',
    ),
    (
      Icons.swap_horiz_outlined,
      'Chuyển khoản',
      'Ngân hàng liên kết · mô phỏng',
    ),
    (
      Icons.account_balance_wallet_outlined,
      'Ví điện tử',
      'Ví điện tử · mô phỏng',
    ),
  ];

  void result(bool success) => Navigator.pushReplacement(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PaymentResultScreen(
        store: widget.store,
        invoice: widget.invoice,
        method: methods[method].$2,
        success: success,
        onHome: widget.onHome,
      ),
    ),
  );

  Future<void> confirm() async {
    await widget.store.pay(widget.invoice, methods[method].$2);
    if (mounted) result(true);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) => FlowPage(
      title: 'Thanh toán',
      subtitle: 'Mô phỏng thanh toán frontend',
      children: [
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
              const Text(
                'Số tiền cần thanh toán',
                style: TextStyle(color: Color(0xFFE3F1FF), fontSize: 11),
              ),
              const SizedBox(height: 5),
              Text(
                formatMoney(widget.invoice.remaining),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${widget.invoice.code} · ${widget.invoice.description}',
                style: const TextStyle(color: Color(0xFFE3F1FF), fontSize: 11),
              ),
            ],
          ),
        ),
        const SectionHeading('Chọn phương thức thanh toán'),
        ...List.generate(methods.length, (index) {
          final item = methods[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: widget.store.busy
                  ? null
                  : () => setState(() => method = index),
              borderRadius: BorderRadius.circular(18),
              child: Panel(
                color: method == index ? AppColors.blueSoft : Colors.white,
                borderColor: method == index
                    ? AppColors.blue
                    : AppColors.border,
                child: Row(
                  children: [
                    IconTile(item.$1),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.$2, style: AppText.cardTitle),
                          Text(item.$3, style: AppText.small),
                        ],
                      ),
                    ),
                    Icon(
                      method == index
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: method == index ? AppColors.blue : AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        const Panel(
          color: AppColors.surfaceSoft,
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Thanh toán an toàn · Bản demo', style: AppText.cardTitle),
              SizedBox(height: 7),
              Text(
                'Đây là luồng thanh toán mô phỏng. Không có giao dịch thật và không gửi dữ liệu thanh toán ra ngoài.',
                style: AppText.small,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppButton(
          'Xác nhận thanh toán',
          onPressed: confirm,
          loading: widget.store.busy,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: widget.store.busy ? null : () => result(false),
            child: const Text(
              'Mô phỏng kết quả thất bại',
              style: TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          ),
        ),
      ],
    ),
  );
}

class PaymentResultScreen extends StatelessWidget {
  const PaymentResultScreen({
    super.key,
    required this.store,
    required this.invoice,
    required this.method,
    required this.success,
    this.onHome,
  });
  final AppStore store;
  final Invoice invoice;
  final String method;
  final bool success;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 70, 18, 30),
            children: [
              Center(
                child: Container(
                  width: 74,
                  height: 74,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: success ? AppColors.greenSoft : AppColors.redSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    success ? Icons.check : Icons.close,
                    size: 38,
                    color: success ? AppColors.green : AppColors.red,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                success ? 'Thanh toán thành công' : 'Thanh toán chưa hoàn tất',
                style: AppText.pageTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                success
                    ? 'Hóa đơn đã được cập nhật trong bản demo. Không có giao dịch thật.'
                    : 'Không thể hoàn tất giao dịch mock. Hóa đơn vẫn đang chờ thanh toán.',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 23),
              Panel(
                child: Column(
                  children: [
                    InfoPair('Mã hóa đơn', invoice.code),
                    InfoPair(
                      'Số tiền',
                      formatMoney(success ? invoice.total : invoice.remaining),
                    ),
                    InfoPair('Phương thức', method),
                    if (success)
                      InfoPair(
                        'Mã giao dịch mock',
                        invoice.transactionCode ?? '—',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 23),
              if (!success) ...[
                AppButton(
                  'Thử lại',
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentScreen(
                        store: store,
                        invoice: invoice,
                        onHome: onHome,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                AppButton(
                  'Chọn phương thức khác',
                  secondary: true,
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentScreen(
                        store: store,
                        invoice: invoice,
                        onHome: onHome,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
              ],
              AppButton(
                'Về hóa đơn',
                secondary: !success,
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 9),
              AppButton(
                'Về trang chủ',
                secondary: true,
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                  onHome?.call();
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController name;
  late final TextEditingController phone;
  late final TextEditingController address;
  late DateTime birthday;
  bool dirty = false;
  bool leaving = false;
  bool confirming = false;
  String? nameError;
  String? phoneError;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.store.patient.name);
    phone = TextEditingController(text: widget.store.patient.phone);
    address = TextEditingController(text: widget.store.patient.address);
    birthday = widget.store.patient.dateOfBirth;
    name.addListener(markDirty);
    phone.addListener(markDirty);
    address.addListener(markDirty);
  }

  void markDirty() {
    if (!dirty) setState(() => dirty = true);
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  void leavePage() {
    setState(() {
      dirty = false;
      leaving = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> confirmLeave() async {
    if (confirming || leaving) return;
    if (!dirty) {
      leavePage();
      return;
    }
    confirming = true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bỏ thay đổi?'),
        content: const Text('Những thay đổi chưa lưu sẽ bị mất.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tiếp tục sửa'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Bỏ thay đổi'),
          ),
        ],
      ),
    );
    confirming = false;
    if (leave == true && mounted) {
      leavePage();
    }
  }

  Future<void> save() async {
    setState(() {
      nameError = name.text.trim().isEmpty ? 'Vui lòng nhập họ và tên.' : null;
      phoneError =
          RegExp(r'^0\d{9,10}$')
              .hasMatch(phone.text.replaceAll(RegExp(r'\s+'), ''))
          ? null
          : 'Số điện thoại không hợp lệ.';
    });
    if (nameError != null || phoneError != null) return;
    await widget.store.saveProfile(
      name.text,
      phone.text,
      birthday,
      address.text,
    );
    if (mounted) {
      leavePage();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty || leaving,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !leaving) confirmLeave();
    },
    child: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text('Chỉnh sửa hồ sơ', style: AppText.section),
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back),
            onPressed: confirmLeave,
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Họ và tên', style: AppText.label),
                        const SizedBox(height: 8),
                        TextField(
                          controller: name,
                          decoration: InputDecoration(errorText: nameError),
                        ),
                        const SizedBox(height: 17),
                        const Text('Số điện thoại', style: AppText.label),
                        const SizedBox(height: 8),
                        TextField(
                          controller: phone,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(errorText: phoneError),
                        ),
                        const SizedBox(height: 17),
                        const Text('Ngày sinh', style: AppText.label),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final selected = await showDatePicker(
                              context: context,
                              initialDate: birthday,
                              firstDate: DateTime(1900),
                              lastDate: DateTime.now(),
                              helpText: 'Chọn ngày sinh',
                            );
                            if (selected != null) {
                              setState(() {
                                birthday = selected;
                                dirty = true;
                              });
                            }
                          },
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                            size: 18,
                          ),
                          label: Text(formatDate(birthday)),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            alignment: Alignment.centerLeft,
                            foregroundColor: AppColors.ink,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 17),
                        const Text('Địa chỉ', style: AppText.label),
                        const SizedBox(height: 8),
                        TextField(
                          controller: address,
                          minLines: 2,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 17),
                        const Text('CCCD/CMND', style: AppText.label),
                        const SizedBox(height: 8),
                        TextField(
                          enabled: false,
                          decoration: InputDecoration(
                            hintText: widget.store.patient.nationalIdMasked,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    'Lưu thay đổi',
                    onPressed: save,
                    loading: widget.store.busy,
                  ),
                  const SizedBox(height: 9),
                  AppButton('Hủy', secondary: true, onPressed: confirmLeave),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.store,
    required this.onAppointment,
    required this.onInvoice,
    required this.onQueue,
  });
  final AppStore store;
  final ValueChanged<Appointment> onAppointment;
  final ValueChanged<Invoice> onInvoice;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => FlowPage(
      title: 'Thông báo',
      subtitle: 'Cập nhật mới nhất từ phòng khám',
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: store.unreadCount == 0 ? null : store.readAllNotices,
            child: const Text(
              'Đánh dấu tất cả đã đọc',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (store.notices.isEmpty)
          const EmptyMessage(
            'Chưa có thông báo',
            'Thông tin mới từ phòng khám sẽ xuất hiện tại đây.',
            icon: Icons.notifications_none,
          )
        else
          ...store.notices.map(
            (notice) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () {
                  store.readNotice(notice);
                  switch (notice.type) {
                    case NoticeType.queue:
                      Navigator.pop(context);
                      onQueue();
                    case NoticeType.appointment:
                      final item = store.nextAppointment;
                      if (item != null) onAppointment(item);
                    case NoticeType.invoice:
                      onInvoice(store.invoices.first);
                    case NoticeType.payment:
                      onInvoice(
                        store.invoices.lastWhere(
                          (item) => item.status == InvoiceStatus.paid,
                        ),
                      );
                    case NoticeType.general:
                      break;
                  }
                },
                borderRadius: BorderRadius.circular(18),
                child: Panel(
                  color: notice.unread ? AppColors.blueSoft : Colors.white,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(switch (notice.type) {
                        NoticeType.queue => Icons.format_list_numbered_outlined,
                        NoticeType.appointment => Icons.calendar_month_outlined,
                        NoticeType.invoice => Icons.receipt_long_outlined,
                        NoticeType.payment => Icons.check_circle_outline,
                        NoticeType.general => Icons.notifications_none,
                      }),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(notice.title, style: AppText.cardTitle),
                            const SizedBox(height: 4),
                            Text(notice.body, style: AppText.small),
                            const SizedBox(height: 6),
                            Text(
                              notice.timeLabel,
                              style: AppText.small.copyWith(
                                color: AppColors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (notice.unread)
                        const Padding(
                          padding: EdgeInsets.only(left: 7, top: 5),
                          child: Icon(
                            Icons.circle,
                            size: 8,
                            color: AppColors.blue,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
