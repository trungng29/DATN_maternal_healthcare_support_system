import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/widgets/auto_refresh.dart';
import '../../../core/widgets/brand_lockup.dart';
import '../../profile/views/edit_profile_screen.dart';
import '../models/booking.dart';
import '../viewmodels/booking_view_model.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.store,
    required this.active,
    required this.onHistory,
    required this.onAppointment,
  });
  final AppStore store;
  final bool active;
  final VoidCallback onHistory;
  final ValueChanged<Appointment> onAppointment;
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with WidgetsBindingObserver {
  late final BookingViewModel vm;
  final notes = TextEditingController();
  final scroll = ScrollController();
  String search = '';
  String specialty = 'all';
  int servicePage = 1;
  bool foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    vm = BookingViewModel(widget.store.dependencies.booking);
    vm.setActive(widget.active && foreground);
    unawaited(vm.initialize());
  }

  @override
  void didUpdateWidget(BookingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    vm.setActive(widget.active && foreground);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    vm.setActive(widget.active && foreground);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    vm.dispose();
    notes.dispose();
    scroll.dispose();
    super.dispose();
  }

  void toTop() {
    if (mounted && scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> next() async {
    await vm.next();
    toTop();
  }

  Future<void> confirm() async {
    if (await vm.confirm(
          notes.text,
          profileComplete: widget.store.patient?.profileStatus == 'COMPLETE',
        ) &&
        mounted) {
      unawaited(widget.store.loadAppointments());
      unawaited(widget.store.loadUpcoming());
      widget.store.refreshNotifications();
      toTop();
    }
  }

  Future<void> editProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(store: widget.store)),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([vm, widget.store.profile]),
    builder: (context, _) => AutoRefresh(
      enabled: widget.active && vm.step == 2 && !vm.busy,
      changes: widget.store.liveUpdates,
      onRefresh: () => vm.loadSlots(background: true),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              children: [
                if (vm.step < 4) ...[
                  _progress(),
                  const SizedBox(height: 16),
                  if (vm.error != null) ...[
                    ErrorCard(
                      vm.error!,
                      onRetry: vm.step == 3 ? confirm : vm.retry,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (vm.loading)
                  const SkeletonList(count: 2)
                else if (vm.step == 1)
                  ..._services()
                else if (vm.step == 2)
                  ..._time()
                else if (vm.step == 3)
                  ..._review()
                else
                  ..._success(),
              ],
            ),
          ),
          if (vm.step == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              child: AppButton(
                'Tiếp tục: Bác sĩ & thời gian',
                onPressed: vm.service == null ? null : next,
              ),
            ),
        ],
      ),
    ),
  );
  Widget _progress() => Row(
    children: [
      for (var step = 1; step <= 3; step++) ...[
        Expanded(
          child: Column(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: vm.step >= step
                    ? AppColors.blue
                    : AppColors.blueSoft,
                child: vm.step > step
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : Text(
                        '$step',
                        style: TextStyle(
                          fontSize: 12,
                          color: vm.step >= step
                              ? Colors.white
                              : AppColors.blue,
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                ['Dịch vụ', 'Bác sĩ & giờ', 'Xác nhận'][step - 1],
                style: AppText.small,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        if (step < 3) const SizedBox(width: 12),
      ],
    ],
  );
  List<Widget> _services() {
    final filtered = vm.services
        .where(
          (item) =>
              (specialty == 'all' || item.specialtyId == specialty) &&
              '${item.name} ${item.summary}'.toLowerCase().contains(
                search.trim().toLowerCase(),
              ),
        )
        .toList();
    final totalPages = ((filtered.length + 5) ~/ 6).clamp(1, 100000);
    final page = servicePage.clamp(1, totalPages);
    final visible = filtered.skip((page - 1) * 6).take(6).toList();
    return [
      const Text('Chọn dịch vụ khám', style: AppText.section),
      const SizedBox(height: 6),
      const Text(
        'Chọn chuyên khoa và dịch vụ phù hợp với nhu cầu của bạn.',
        style: AppText.small,
      ),
      const SizedBox(height: 14),
      TextField(
        decoration: const InputDecoration(
          labelText: 'Tìm dịch vụ',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (value) => setState(() {
          search = value;
          servicePage = 1;
        }),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: specialty,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Chuyên khoa'),
        items: [
          const DropdownMenuItem(
            value: 'all',
            child: Text('Tất cả chuyên khoa'),
          ),
          for (final item in vm.specialties)
            DropdownMenuItem(
              value: item.id,
              child: Text(item.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => setState(() {
          specialty = value ?? 'all';
          servicePage = 1;
        }),
      ),
      const SizedBox(height: 16),
      if (visible.isEmpty && vm.error == null)
        const EmptyMessage(
          'Chưa có dịch vụ phù hợp',
          'Thử đổi chuyên khoa hoặc từ khóa tìm kiếm.',
          icon: Icons.medical_services_outlined,
        ),
      for (final item in visible)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => vm.selectService(item),
            borderRadius: BorderRadius.circular(18),
            child: Panel(
              color: vm.service?.id == item.id
                  ? AppColors.blueSoft
                  : AppColors.surface,
              borderColor: vm.service?.id == item.id
                  ? AppColors.blue
                  : AppColors.border,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    vm.service?.id == item.id
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: AppColors.blue,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: AppText.cardTitle),
                        if (item.summary.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            item.summary,
                            style: AppText.small,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (item.baseAmount != null)
                              Text(
                                'Từ ${formatMoney(item.baseAmount!)}',
                                style: AppText.label.copyWith(
                                  color: AppColors.blue,
                                ),
                              ),
                            if (item.durationMinutes != null)
                              Text(
                                '${item.durationMinutes} phút',
                                style: AppText.small,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 8),
      if (totalPages > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Trang dịch vụ trước',
              icon: const Icon(Icons.chevron_left),
              onPressed: page > 1
                  ? () {
                      setState(() => servicePage = page - 1);
                      toTop();
                    }
                  : null,
            ),
            Text('Trang $page / $totalPages', style: AppText.small),
            IconButton(
              tooltip: 'Trang dịch vụ sau',
              icon: const Icon(Icons.chevron_right),
              onPressed: page < totalPages
                  ? () {
                      setState(() => servicePage = page + 1);
                      toTop();
                    }
                  : null,
            ),
          ],
        ),
    ];
  }

  List<Widget> _time() => [
    Text(vm.service?.name ?? '', style: AppText.section),
    const SizedBox(height: 14),
    for (final mode in BookingMode.values)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: vm.canChange ? () => vm.selectMode(mode) : null,
          borderRadius: BorderRadius.circular(18),
          child: Panel(
            color: vm.mode == mode ? AppColors.blueSoft : AppColors.surface,
            borderColor: vm.mode == mode ? AppColors.blue : AppColors.border,
            child: Row(
              children: [
                Icon(
                  mode == BookingMode.rank
                      ? Icons.local_hospital_outlined
                      : Icons.person_outline,
                  color: AppColors.blue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode == BookingMode.rank
                            ? 'Bệnh viện tự động sắp xếp'
                            : 'Chỉ định bác sĩ theo yêu cầu',
                        style: AppText.cardTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mode == BookingMode.rank
                            ? 'Bác sĩ chuyên khoa tiêu chuẩn'
                            : 'Chọn bác sĩ phù hợp với dịch vụ',
                        style: AppText.small,
                      ),
                    ],
                  ),
                ),
                if (vm.mode == mode)
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.blue,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    if (vm.mode == BookingMode.doctor) ...[
      const SizedBox(height: 8),
      if (vm.doctorsLoading)
        const SkeletonList(count: 1)
      else if (vm.doctors.isEmpty)
        const EmptyMessage(
          'Chưa có bác sĩ phù hợp',
          'Bạn có thể chọn bệnh viện tự động sắp xếp.',
        )
      else
        DropdownButtonFormField<String>(
          key: ValueKey('${vm.service?.id}/${vm.doctor?.id}'),
          initialValue: vm.doctor?.id,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Chọn bác sĩ'),
          items: [
            for (final item in vm.doctors)
              DropdownMenuItem(
                value: item.id,
                child: Text(
                  [
                    item.title,
                    item.name,
                  ].where((part) => part.isNotEmpty).join(' '),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: vm.canChange
              ? (value) {
                  if (value != null) {
                    unawaited(
                      vm.selectDoctor(
                        vm.doctors.firstWhere((doctor) => doctor.id == value),
                      ),
                    );
                  }
                }
              : null,
        ),
    ],
    const SizedBox(height: 20),
    const Text('Chọn ngày khám', style: AppText.cardTitle),
    const SizedBox(height: 8),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final date in vm.dates)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(formatDate(date)),
                selected: vm.date == bookingDate(date),
                selectedColor: AppColors.blueSoft,
                onSelected: vm.canChange
                    ? (_) => vm.selectDate(bookingDate(date))
                    : null,
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    const Text('Chọn khung giờ', style: AppText.cardTitle),
    const SizedBox(height: 10),
    if (vm.slotsLoading && vm.slots.isEmpty)
      const SkeletonList(count: 1)
    else if (vm.slotsError != null)
      ErrorCard(vm.slotsError!, onRetry: vm.loadSlots)
    else if (vm.mode == BookingMode.doctor && vm.doctor == null)
      const Text('Chọn bác sĩ để xem giờ khám còn trống.', style: AppText.small)
    else if (vm.slots.isEmpty)
      const EmptyMessage(
        'Chưa có khung giờ trống',
        'Vui lòng chọn ngày hoặc bác sĩ khác.',
        icon: Icons.event_busy_outlined,
      )
    else ...[
      for (final morning in [true, false])
        if (vm.slots.any(
          (slot) => (slot.clinicStart.hour < 12) == morning,
        )) ...[
          Text(morning ? 'Buổi sáng' : 'Buổi chiều', style: AppText.small),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in vm.slots.where(
                (slot) => (slot.clinicStart.hour < 12) == morning,
              ))
                OutlinedButton(
                  onPressed: vm.canChange && slot.available && !vm.slotsLoading
                      ? () => vm.selectSlot(slot)
                      : null,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: vm.slot?.key == slot.key
                        ? AppColors.blueSoft
                        : AppColors.surface,
                    side: BorderSide(
                      color: vm.slot?.key == slot.key
                          ? AppColors.blue
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    '${formatTime(slot.clinicStart)} – ${formatTime(slot.clinicEnd)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
    ],
    if (vm.slot != null) ...[const SizedBox(height: 12), _countdown()],
    const SizedBox(height: 16),
    _price(),
    const SizedBox(height: 18),
    AppButton(
      'Tiếp tục: Thông tin & xác nhận',
      onPressed:
          vm.slot == null || vm.expired || vm.quoteLoading || vm.quote == null
          ? null
          : next,
    ),
    TextButton(
      onPressed: vm.canChange
          ? () {
              vm.back();
              toTop();
            }
          : null,
      child: const Text('Quay lại chọn dịch vụ'),
    ),
  ];
  Widget _countdown() => Panel(
    color: AppColors.blueSoft,
    child: Text(
      vm.expired
          ? 'Hết thời gian xác nhận. Vui lòng chọn lại khung giờ.'
          : 'Vui lòng xác nhận trong ${(vm.remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(vm.remainingSeconds % 60).toString().padLeft(2, '0')}. Khung giờ có thể thay đổi trước khi bạn xác nhận.',
      style: AppText.small,
    ),
  );
  Widget _price() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Chi phí dự kiến', style: AppText.cardTitle),
        if (vm.quoteLoading)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(),
          ),
        if (vm.quoteError != null) ...[
          const SizedBox(height: 8),
          ErrorCard(vm.quoteError!, onRetry: vm.loadQuote),
        ],
        InfoPair(
          'Giá dịch vụ niêm yết',
          vm.quote == null ? '—' : formatMoney(vm.quote!.base),
        ),
        InfoPair(
          'Phụ phí bác sĩ theo yêu cầu',
          vm.quote == null ? '—' : formatMoney(vm.quote!.surcharge),
        ),
        const Divider(color: AppColors.border),
        InfoPair(
          'Tổng tạm tính',
          vm.quote == null ? '—' : formatMoney(vm.quote!.total),
        ),
        const Text(
          'Thanh toán tại quầy tiếp đón khi đến khám.',
          style: AppText.small,
        ),
      ],
    ),
  );
  List<Widget> _review() {
    final patient = widget.store.patient!;
    return [
      const Text('Thông tin & xác nhận', style: AppText.section),
      const SizedBox(height: 14),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hồ sơ người khám', style: AppText.cardTitle),
            InfoPair('Họ và tên', patient.name),
            InfoPair('Ngày sinh', formatDate(patient.dateOfBirth)),
            InfoPair('Điện thoại', patient.phone),
            InfoPair('CCCD / CMND', patient.nationalIdMasked ?? '—'),
            InfoPair(
              'Địa chỉ',
              patient.address.isEmpty ? '—' : patient.address,
            ),
            TextButton(
              onPressed: vm.canChange ? editProfile : null,
              child: const Text('Chỉnh sửa thông tin người khám'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Thông tin lịch hẹn', style: AppText.cardTitle),
            InfoPair('Dịch vụ', vm.service!.name),
            InfoPair('Bác sĩ', vm.doctor?.name ?? 'Bệnh viện tự động sắp xếp'),
            InfoPair('Ngày khám', formatDate(vm.slot!.clinicStart)),
            InfoPair(
              'Giờ khám',
              '${formatTime(vm.slot!.clinicStart)} – ${formatTime(vm.slot!.clinicEnd)}',
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: notes,
        maxLength: 2000,
        maxLines: 3,
        readOnly: !vm.canChange,
        decoration: const InputDecoration(
          labelText: 'Lý do khám / thông tin thêm (không bắt buộc)',
          alignLabelWithHint: true,
          hintText: 'Tuần thai hoặc triệu chứng để bác sĩ chuẩn bị trước...',
        ),
      ),
      const SizedBox(height: 10),
      _price(),
      if (vm.service?.pretermPredictionEnabled == true) ...[
        const SizedBox(height: 12),
        Panel(
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: vm.pretermResearchConsent,
            onChanged: vm.canChange
                ? (value) => vm.setPretermResearchConsent(value ?? false)
                : null,
            title: const Text(
              'Tôi đồng ý sử dụng dữ liệu thu thập trong ca khám để nghiên cứu và hỗ trợ dự đoán sinh non.',
            ),
            subtitle: const Text(
              'Bạn vẫn có thể đặt lịch và khám nếu bỏ trống lựa chọn này.',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
      ],
      const SizedBox(height: 12),
      if (!vm.awaitingResult) _countdown(),
      const SizedBox(height: 12),
      const Panel(
        color: AppColors.blueSoft,
        child: Text(
          'Vui lòng có mặt trước giờ hẹn 10–15 phút và mang theo CCCD/CMND đến quầy tiếp đón. Liên hệ bệnh viện nếu cần đổi hoặc hủy lịch.',
          style: AppText.small,
        ),
      ),
      const SizedBox(height: 18),
      AppButton(
        vm.awaitingResult
            ? 'Thử lại xác nhận'
            : patient.profileStatus != 'COMPLETE'
            ? 'Hoàn thiện hồ sơ để đặt lịch'
            : 'Xác nhận đặt lịch khám',
        loading: vm.busy,
        onPressed:
            !vm.busy &&
                patient.profileStatus != 'COMPLETE' &&
                !vm.awaitingResult
            ? editProfile
            : vm.canConfirm
            ? confirm
            : null,
        icon: Icons.check,
      ),
      TextButton(
        onPressed: vm.canChange
            ? () {
                vm.back();
                toTop();
              }
            : null,
        child: const Text('Quay lại chọn thời gian'),
      ),
    ];
  }

  List<Widget> _success() {
    final item = vm.created!;
    return [
      const Icon(Icons.check_circle, size: 48, color: AppColors.green),
      const SizedBox(height: 12),
      const Text(
        'Đặt lịch thành công',
        style: AppText.pageTitle,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandLockup(compact: true),
            const Divider(height: 28, color: AppColors.border),
            const Text('PHIẾU HẸN KHÁM', style: AppText.small),
            const SizedBox(height: 8),
            SelectableText(item.code, style: AppText.pageTitle),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: item.code));
                if (mounted) {
                  showAppMessage(context, 'Đã sao chép mã lịch hẹn.');
                }
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Sao chép mã hẹn'),
            ),
            InfoPair('Người khám', widget.store.patient!.name),
            InfoPair('Dịch vụ', item.service),
            InfoPair('Ngày khám', formatDate(item.startAt)),
            InfoPair(
              'Giờ khám',
              '${formatTime(item.startAt)} – ${formatTime(item.endAt)}',
            ),
            InfoPair('Phòng khám', item.room),
            if (item.estimatedTotal != null)
              InfoPair('Chi phí dự kiến', formatMoney(item.estimatedTotal!)),
            StatusPill(item.statusLabel, tone: appointmentTone(item)),
          ],
        ),
      ),
      const SizedBox(height: 18),
      AppButton(
        'Xem chi tiết lịch hẹn',
        onPressed: () => widget.onAppointment(item),
      ),
      const SizedBox(height: 10),
      AppButton(
        'Về lịch của tôi',
        secondary: true,
        onPressed: widget.onHistory,
      ),
      TextButton(
        onPressed: () {
          notes.clear();
          vm.startOver();
          unawaited(vm.initialize());
          toTop();
        },
        child: const Text('Đặt lịch khác'),
      ),
    ];
  }
}
