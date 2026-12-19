import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/widgets/auto_refresh.dart';
import '../../../core/widgets/brand_lockup.dart';
import '../../profile/views/edit_profile_screen.dart';
import '../models/booking.dart';
import '../widgets/booking_controls.dart';
import '../viewmodels/booking_view_model.dart';

/// Owned by the signed-in tab shell, never persisted to disk.
class BookingDraft {
  BookingDraft(AppStore store)
    : vm = BookingViewModel(store.dependencies.booking);
  final BookingViewModel vm;
  String notes = '', search = '', specialty = 'all';
  int page = 1;
  void dispose() => vm.dispose();
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.store,
    required this.active,
    required this.draft,
    required this.onHistory,
    required this.onAppointment,
  });
  final AppStore store;
  final bool active;
  final BookingDraft draft;
  final VoidCallback onHistory;
  final ValueChanged<Appointment> onAppointment;
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with WidgetsBindingObserver {
  late final BookingViewModel vm;
  late final TextEditingController notes, searchText;
  final scroll = ScrollController();
  String search = '';
  String specialty = 'all';
  int servicePage = 1;
  bool foreground = true;
  Appointment? updatedTicket;
  bool ticketStale = false;

  Future<void> refreshVisibleStep() async {
    if (vm.step == 2) return vm.loadSlots(background: true);
    final receipt = vm.created;
    if (receipt == null || vm.step != 4) return;
    try {
      final item = await widget.store.dependencies.appointments.detail(
        receipt.id,
      );
      if (!mounted || vm.created?.id != receipt.id || item.id != receipt.id) {
        return;
      }
      final statusChanged = (updatedTicket ?? receipt).status != item.status;
      setState(() {
        updatedTicket = item;
        ticketStale = false;
      });
      if (statusChanged) toTop();
    } catch (_) {
      if (mounted && vm.created?.id == receipt.id) {
        setState(() => ticketStale = true);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    final draft = widget.draft;
    vm = draft.vm;
    search = draft.search;
    specialty = draft.specialty;
    servicePage = draft.page;
    notes = TextEditingController(text: draft.notes);
    searchText = TextEditingController(text: search);

    vm.setActive(widget.active && foreground);
    if (vm.services.isEmpty) {
      unawaited(vm.initialize());
    } else if (vm.step == 3 && vm.expired && vm.canChange) {
      vm.back();
    }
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
    vm.setActive(false);
    widget.draft
      ..notes = notes.text
      ..search = search
      ..specialty = specialty
      ..page = servicePage;
    searchText.dispose();
    notes.dispose();
    scroll.dispose();
    super.dispose();
  }

  void toTop() {
    if (mounted && scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> discardDraft() async {
    if (!vm.canChange) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bỏ bản nháp?'),
        content: const Text(
          'Dịch vụ, khung giờ và ghi chú bạn đã chọn sẽ được xóa khỏi bản nháp.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Giữ lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bỏ bản nháp'),
          ),
        ],
      ),
    );
    if (discard != true || !mounted || !vm.canChange) return;
    notes.clear();
    searchText.clear();
    search = '';
    specialty = 'all';
    servicePage = 1;
    vm.startOver();
    toTop();
  }

  Future<void> next() async {
    FocusScope.of(context).unfocus();
    final pending = vm.next();
    toTop();
    await pending;
  }

  Future<void> confirm() async {
    FocusScope.of(context).unfocus();
    if (await vm.confirm(
          notes.text,
          profileComplete: widget.store.patient?.profileStatus == 'COMPLETE',
        ) &&
        mounted) {
      unawaited(widget.store.loadAppointments());
      unawaited(widget.store.loadUpcoming());
      widget.store.refreshNotifications();
    }
    if (mounted) toTop();
  }

  Future<void> editProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(store: widget.store)),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([vm, widget.store.profile]),
    builder: (context, _) => PopScope(
      canPop: !vm.busy && (vm.step == 1 || vm.step == 4 || vm.awaitingResult),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && vm.canChange) {
          vm.back();
          toTop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            vm.step == 4 ? 'Phiếu hẹn' : 'Đặt lịch khám',
            style: AppText.section,
          ),
          actions: [
            if (vm.step < 4)
              TextButton(
                onPressed: vm.busy ? null : widget.onHistory,
                child: const Text('Lịch của tôi'),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AutoRefresh(
                enabled:
                    widget.active && (vm.step == 2 || vm.step == 4) && !vm.busy,
                refreshKey: vm.created?.id,
                changes: widget.store.liveUpdates,
                onRefresh: refreshVisibleStep,
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        controller: scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 9, 16, 24),
                        children: [
                          if (vm.step < 4) ...[
                            BookingProgress(vm.step),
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
                    if (vm.step <= 2 &&
                        !vm.loading &&
                        MediaQuery.viewInsetsOf(context).bottom == 0)
                      _nextBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _nextBar() {
    final first = vm.step == 1;
    final ready = first
        ? vm.service != null
        : vm.slot != null &&
              !vm.expired &&
              !vm.slotsLoading &&
              !vm.quoteLoading &&
              vm.quote != null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!first && vm.quote != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        vm.slot == null
                            ? 'Tạm tính'
                            : '${formatTime(vm.slot!.clinicStart)} – ${formatTime(vm.slot!.clinicEnd)}',
                        style: AppText.label.copyWith(
                          color: AppColors.brandSlate,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        formatMoney(vm.quote!.total),
                        style: AppText.section.copyWith(color: AppColors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            if (!first && vm.quoteError != null)
              TextButton(
                onPressed: () => vm.loadQuote(refresh: true),
                child: const Text('Chưa tải được giá · Thử lại'),
              ),
            BookingNext(
              first ? 'Chọn bác sĩ và thời gian' : 'Kiểm tra thông tin',
              onPressed: ready ? next : null,
            ),
          ],
        ),
      ),
    );
  }

  void _search(String text) => setState(() {
    search = text;
    servicePage = 1;
  });

  Future<void> _chooseSpecialty() async {
    FocusScope.of(context).unfocus();
    final selected = await _pick('Chọn chuyên khoa', specialty, {
      'all': 'Tất cả chuyên khoa',
      for (final s in vm.specialties) s.id: s.name,
    }, Icons.local_hospital_outlined);
    if (selected != null && mounted) {
      setState(() {
        specialty = selected;
        servicePage = 1;
      });
    }
  }

  Future<String?> _pick(
    String title,
    String? id,
    Map<String, String> options,
    IconData icon,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * .67,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Text(title, style: AppText.section),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 5),
                  itemBuilder: (context, i) {
                    final entry = options.entries.elementAt(i);
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      selected: entry.key == id,
                      selectedTileColor: AppColors.blueSoft,
                      leading: IconTile(icon, size: 36),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      title: Text(entry.value, style: AppText.cardTitle),
                      trailing: entry.key == id
                          ? const Icon(
                              Icons.check_circle,
                              color: AppColors.blue,
                              size: 21,
                            )
                          : null,
                      onTap: () => Navigator.pop(ctx, entry.key),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
      Text(
        'Chọn dịch vụ khám',
        style: AppText.pageTitle.copyWith(fontSize: 20),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: searchText,
        textInputAction: TextInputAction.search,
        style: AppText.body,
        decoration: InputDecoration(
          hintText: 'Tìm tên dịch vụ',
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.blue,
            size: 22,
          ),
          suffixIcon: search.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xóa tìm kiếm',
                  onPressed: () {
                    searchText.clear();
                    _search('');
                  },
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 13,
            horizontal: 14,
          ),
        ),
        onChanged: _search,
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Flexible(
            fit: FlexFit.tight,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 9,
                  ),
                ),
                onPressed: _chooseSpecialty,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        vm.specialties
                                .where((s) => s.id == specialty)
                                .firstOrNull
                                ?.name ??
                            'Tất cả chuyên khoa',
                        style: AppText.label.copyWith(color: AppColors.blue),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${filtered.length} dịch vụ',
            style: AppText.small.copyWith(color: AppColors.brandSlate),
          ),
        ],
      ),
      const SizedBox(height: 4),
      if (visible.isEmpty && vm.error == null)
        const EmptyMessage(
          'Chưa có dịch vụ phù hợp',
          'Thử đổi chuyên khoa hoặc từ khóa tìm kiếm.',
          icon: Icons.medical_services_outlined,
        ),
      if (vm.service != null && !visible.any((s) => s.id == vm.service!.id))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Đang chọn · ${vm.service!.name}', style: AppText.label),
        ),
      for (final item in visible)
        Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: BookingServiceTile(
            service: item,
            selected: vm.service?.id == item.id,
            onTap: () {
              FocusScope.of(context).unfocus();
              vm.selectService(item);
            },
          ),
        ),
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
      if (vm.service != null && vm.canChange)
        TextButton(onPressed: discardDraft, child: const Text('Bỏ bản nháp')),
    ];
  }

  String _doctorName(BookingDoctor doctor) => [
    if (doctor.title.trim().isNotEmpty && !doctor.name.startsWith(doctor.title))
      doctor.title.trim(),
    doctor.name,
  ].join(' ');

  Future<void> _chooseDoctor() async {
    final value = await _pick('Chọn bác sĩ', vm.doctor?.id, {
      for (final doctor in vm.doctors) doctor.id: _doctorName(doctor),
    }, Icons.person_outline_rounded);
    if (!mounted || value == null || !vm.canChange) return;
    final chosen = vm.doctors.where((d) => d.id == value).firstOrNull;
    if (chosen != null) await vm.selectDoctor(chosen);
  }

  void _previous() {
    FocusScope.of(context).unfocus();
    vm.back();
    toTop();
  }

  List<Widget> _time() => [
    Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: IconTile(serviceIcon(vm.service!.name)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        title: Text(vm.service!.name, style: AppText.cardTitle),
        trailing: TextButton(
          onPressed: vm.canChange ? _previous : null,
          child: const Text('Đổi'),
        ),
      ),
    ),
    const SectionHeading('Chọn bác sĩ'),
    BookingModePicker(
      mode: vm.mode,
      onChanged: vm.canChange ? vm.selectMode : null,
    ),
    if (vm.mode == BookingMode.doctor) ...[
      const SizedBox(height: 10),
      if (vm.doctorsLoading)
        const SkeletonList(count: 1)
      else if (vm.doctors.isEmpty)
        const EmptyMessage(
          'Chưa có bác sĩ phù hợp',
          'Bạn có thể chọn bệnh viện sắp xếp.',
        )
      else
        Panel(
          padding: EdgeInsets.zero,
          child: ListTile(
            onTap: vm.canChange ? _chooseDoctor : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            leading: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.blue,
            ),
            title: Text(
              vm.doctor == null ? 'Chọn bác sĩ khám' : _doctorName(vm.doctor!),
              style: AppText.cardTitle,
            ),
            trailing: const Icon(
              Icons.expand_more_rounded,
              color: AppColors.blue,
            ),
          ),
        ),
    ],
    const SectionHeading('Ngày khám'),
    BookingDays(
      days: vm.dates,
      selected: vm.date,
      onChanged: vm.canChange ? vm.selectDate : null,
    ),
    const SectionHeading('Khung giờ khám'),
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
    else
      BookingTimes(
        slots: vm.slots,
        selected: vm.slot,
        onSelected: vm.canChange && !vm.slotsLoading ? vm.selectSlot : null,
      ),
    if (vm.slot != null) _countdown(),
    if (vm.quoteError != null) Text(vm.quoteError!, style: AppText.small),
  ];

  Widget _countdown() {
    final left = vm.remainingSeconds;
    final time =
        '${(left ~/ 60).toString().padLeft(2, '0')}:${(left % 60).toString().padLeft(2, '0')}';
    return Panel(
      color: vm.expired ? AppColors.orangeSoft : AppColors.blueSoft,
      padding: const EdgeInsets.all(12),
      radius: 15,
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 20, color: AppColors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              vm.expired
                  ? 'Hết thời gian xác nhận. Vui lòng chọn lại khung giờ.'
                  : 'Còn $time để xác nhận. Khung giờ vẫn có thể thay đổi.',
              style: AppText.small.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _price() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.quoteLoading) const LinearProgressIndicator(),
        if (vm.quoteError != null)
          ErrorCard(vm.quoteError!, onRetry: () => vm.loadQuote(refresh: true)),
        InfoPair(
          'Giá dịch vụ',
          vm.quote == null ? '—' : formatMoney(vm.quote!.base),
        ),
        if (vm.quote?.surcharge != 0)
          InfoPair(
            'Phụ phí chọn bác sĩ',
            vm.quote == null ? '—' : formatMoney(vm.quote!.surcharge),
          ),
        const Divider(height: 20, color: AppColors.border),
        Row(
          children: [
            const Expanded(
              child: Text('Tổng tạm tính', style: AppText.cardTitle),
            ),
            Flexible(
              child: Text(
                vm.quote == null ? '—' : formatMoney(vm.quote!.total),
                style: AppText.section.copyWith(color: AppColors.blue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Thanh toán tại quầy tiếp đón khi đến khám.',
          style: AppText.small,
        ),
      ],
    ),
  );

  Widget _summaryRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Icon(icon, color: AppColors.surface, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppText.body.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  List<Widget> _review() {
    final patient = widget.store.patient!;
    final slot = vm.slot!;
    return [
      Panel(
        color: AppColors.blue,
        borderColor: AppColors.blue,
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vm.service!.name,
              style: AppText.pageTitle.copyWith(
                fontSize: 19,
                color: AppColors.surface,
              ),
            ),
            _summaryRow(
              Icons.calendar_today_outlined,
              '${formatDate(slot.clinicStart)}   ·   ${formatTime(slot.clinicStart)} – ${formatTime(slot.clinicEnd)}',
            ),
            _summaryRow(
              Icons.medical_services_outlined,
              vm.doctor == null
                  ? 'Bệnh viện sắp xếp bác sĩ'
                  : _doctorName(vm.doctor!),
            ),
          ],
        ),
      ),
      SectionHeading(
        'Người khám',
        action: 'Chỉnh sửa',
        onAction: vm.canChange ? editProfile : null,
      ),
      Panel(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconTile(Icons.person_outline_rounded, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(patient.name, style: AppText.cardTitle),
                      Text(
                        formatDate(patient.dateOfBirth),
                        style: AppText.small.copyWith(
                          color: AppColors.brandSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20, color: AppColors.border),
            InfoPair('Điện thoại', displayPhone(patient.phone)),
            InfoPair('CCCD/CMND', patient.identityLabel),
            if (patient.address.isNotEmpty) ...[
              const SizedBox(height: 6),
              const Text('Địa chỉ', style: AppText.small),
              const SizedBox(height: 4),
              Text(patient.address, style: AppText.label),
              const SizedBox(height: 5),
            ],
          ],
        ),
      ),
      const SectionHeading('Lý do khám'),
      TextField(
        controller: notes,
        maxLength: 2000,
        minLines: 2,
        maxLines: 4,
        style: AppText.body,
        readOnly: !vm.canChange,
        decoration: const InputDecoration(
          hintText: 'Tuần thai hoặc triệu chứng cần trao đổi với bác sĩ (không bắt buộc)',
          hintMaxLines: 3,
          counterText: '',
        ),
      ),
      const SectionHeading('Chi phí dự kiến'),
      _price(),
      if (vm.service?.pretermPredictionEnabled == true) ...[
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: vm.pretermResearchConsent,
            onChanged: vm.canChange
                ? (value) => vm.setPretermResearchConsent(value ?? false)
                : null,
            title: const Text(
              'Tôi đồng ý sử dụng dữ liệu thu thập trong ca khám để nghiên cứu và hỗ trợ dự đoán sinh non.',
              style: AppText.body,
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
      const Text(
        'Đến trước giờ hẹn 10–15 phút và mang theo CCCD/CMND. Liên hệ bệnh viện nếu cần đổi hoặc hủy lịch.',
        style: AppText.small,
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

  Widget _receiptTime(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: AppColors.blue),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: AppText.label.copyWith(color: AppColors.blue)),
      ),
    ],
  );

  List<Widget> _success() {
    final original = vm.created!;
    final item = updatedTicket?.id == original.id ? updatedTicket! : original;
    final booked = item.status == AppointmentStatus.booked;
    final changed =
        item.startAt != original.startAt ||
        item.endAt != original.endAt ||
        item.doctorId != original.doctorId;
    return [
      Center(
        child: CircleAvatar(
          radius: 30,
          backgroundColor: booked ? AppColors.greenSoft : AppColors.blueSoft,
          child: Icon(
            booked ? Icons.check_rounded : Icons.event_note_outlined,
            size: 34,
            color: booked ? AppColors.green : AppColors.blue,
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        !booked
            ? item.statusLabel
            : changed
            ? 'Lịch hẹn đã thay đổi'
            : 'Đặt lịch thành công',
        style: AppText.pageTitle,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 18),
      if (ticketStale)
        ErrorCard(
          'Đang hiển thị phiếu đã lưu. Chưa cập nhật được lịch mới nhất.',
          onRetry: refreshVisibleStep,
        ),
      Panel(
        radius: 22,
        padding: EdgeInsets.zero,
        shadow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: BrandLockup(compact: true),
            ),
            Container(
              color: AppColors.blueSoft,
              padding: const EdgeInsets.fromLTRB(16, 13, 6, 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mã lịch hẹn',
                          style: AppText.small.copyWith(
                            color: AppColors.brandSlate,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          item.code,
                          style: AppText.section.copyWith(
                            color: AppColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sao chép mã hẹn',
                    icon: const Icon(
                      Icons.content_copy_rounded,
                      color: AppColors.blue,
                      size: 20,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: item.code));
                      if (mounted) {
                        showAppMessage(context, 'Đã sao chép mã lịch hẹn.');
                      }
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.service, style: AppText.section),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _receiptTime(
                        Icons.calendar_today_outlined,
                        formatDate(clinicTime(item.startAt)),
                      ),
                      _receiptTime(
                        Icons.schedule_rounded,
                        '${formatTime(clinicTime(item.startAt))} – ${formatTime(clinicTime(item.endAt))}',
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.border),
                  InfoPair('Người khám', widget.store.patient!.name),
                  if (item.status == AppointmentStatus.reassignmentRequired)
                    const InfoPair('Bác sĩ', 'Đang phân công lại')
                  else ...[
                    if (item.doctorId != null &&
                        item.doctor != 'Chưa có thông tin bác sĩ')
                      InfoPair('Bác sĩ', item.doctor)
                    else if (!changed &&
                        vm.doctor != null &&
                        item.doctorId == vm.doctor!.id)
                      InfoPair('Bác sĩ', _doctorName(vm.doctor!)),
                    InfoPair('Phòng khám', item.room),
                  ],
                  if (item.cancellationReason?.isNotEmpty == true)
                    InfoPair('Lý do hủy', item.cancellationReason!),
                ],
              ),
            ),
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
          searchText.clear();
          search = '';
          specialty = 'all';
          servicePage = 1;
          updatedTicket = null;
          ticketStale = false;
          vm.startOver();
          unawaited(vm.initialize());
          toTop();
        },
        child: const Text('Đặt lịch khác'),
      ),
    ];
  }
}
