import '../viewmodels/profile_editor_view_model.dart';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.store,
    this.onboarding = false,
  });
  final AppStore store;
  final bool onboarding;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final nationalId = TextEditingController();
  final birthdayText = TextEditingController();
  DateTime? birthday;
  int? expectedVersion;
  bool dirty = false;
  late final ProfileEditorViewModel vm;
  bool get saving => vm.saving;
  bool leaving = false;
  final scroll = ScrollController();
  bool get conflict => vm.conflict;
  String? get error => vm.error;
  @override
  void initState() {
    super.initState();
    vm = ProfileEditorViewModel(
      saveProfile: widget.store.saveProfile,
      reloadProfile: widget.store.reloadPatient,
    );
    vm.addListener(_changed);
    fill(widget.store.patient);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void fill(Patient? patient) {
    name.text = patient?.name ?? widget.store.registrationDraft?.name ?? '';
    phone.text = localPhone(patient?.phone ?? '');
    address.text = patient?.address ?? '';
    nationalId.text = patient?.nationalId ?? '';
    birthday = patient?.dateOfBirth;
    birthdayText.text = birthday == null ? '' : formatDate(birthday!);
    expectedVersion = patient?.version;
    dirty = false;
  }

  @override
  void dispose() {
    vm.removeListener(_changed);
    scroll.dispose();
    vm.dispose();
    name.dispose();
    phone.dispose();
    address.dispose();
    nationalId.dispose();
    birthdayText.dispose();
    super.dispose();
  }

  Future<void> pickBirthday() async {
    if (saving) return;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: birthday ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Chọn ngày sinh',
    );
    if (picked != null && mounted) {
      setState(() {
        birthday = picked;
        birthdayText.text = formatDate(picked);
        dirty = true;
      });
    }
  }

  Future<void> leave() async {
    if (saving) return;
    if (dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bỏ thay đổi?'),
          content: const Text('Những thay đổi chưa lưu sẽ bị mất.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tiếp tục sửa'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Bỏ thay đổi'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    if (!mounted) return;
    setState(() => leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> save() async {
    if (saving) return;
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && invalid.first.mounted) {
          Scrollable.ensureVisible(
            invalid.first.context,
            alignment: .35,
            duration: const Duration(milliseconds: 200),
          );
        }
      });
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await vm.save(
      name: name.text,
      phone: phone.text,
      birthday: birthday!,
      address: address.text,
      nationalId: nationalId.text.trim().isEmpty
          ? null
          : nationalId.text.trim(),
      expectedVersion: expectedVersion,
    );
    if (mounted && !success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) {
          scroll.animateTo(
            scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
    if (mounted && success && !widget.onboarding) {
      setState(() {
        dirty = false;
        leaving = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> reload() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tải hồ sơ mới?'),
        content: const Text(
          'Nội dung đang sửa sẽ được thay bằng hồ sơ mới nhất từ phòng khám.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ nội dung đang sửa'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tải hồ sơ mới'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final patient = await vm.reload();
    if (mounted && patient != null) {
      setState(() => fill(patient));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving && (!dirty || leaving),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !widget.onboarding) leave();
    },
    child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.onboarding,
        leading: widget.onboarding
            ? null
            : IconButton(
                tooltip: 'Quay lại',
                onPressed: leave,
                icon: const Icon(Icons.arrow_back),
              ),
        title: Text(widget.onboarding ? 'Hoàn thiện hồ sơ' : 'Chỉnh sửa hồ sơ'),
        actions: [
          if (widget.onboarding)
            TextButton(
              onPressed: saving ? null : widget.store.logout,
              child: const Text('Đăng xuất'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Expanded(
                  child: Form(
                    key: form,
                    onChanged: () {
                      if (!dirty) setState(() => dirty = true);
                    },
                    child: ListView(
                      controller: scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.onboarding)
                              const Text(
                                'Thêm thông tin để phòng khám xác định đúng hồ sơ của bạn.',
                                style: AppText.body,
                              ),
                            const SectionHeading('Thông tin cá nhân'),
                            _group([
                              _field(
                                icon: Icons.person_outline_rounded,
                                label: 'Họ và tên *',
                                hint: 'Nhập họ và tên',
                                controller: name,
                                maxLength: 150,
                                capitalization: TextCapitalization.words,
                                validator: (value) =>
                                    (value?.trim().length ?? 0) >= 2
                                    ? null
                                    : 'Họ và tên cần ít nhất 2 ký tự.',
                              ),
                              _field(
                                icon: Icons.calendar_today_outlined,
                                label: 'Ngày sinh *',
                                hint: 'Chọn ngày sinh',
                                controller: birthdayText,
                                onTap: pickBirthday,
                                trailing: Icons.keyboard_arrow_down_rounded,
                                validator: (_) => birthday == null
                                    ? 'Vui lòng chọn ngày sinh.'
                                    : null,
                              ),
                              _field(
                                icon: Icons.badge_outlined,
                                label: 'CCCD/CMND',
                                controller: nationalId,
                                hint: 'Không bắt buộc',
                                keyboard: TextInputType.number,
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty ||
                                        RegExp(r'^(\d{9}|\d{12})$')
                                            .hasMatch(value!.trim())
                                    ? null
                                    : 'CCCD/CMND cần 9 hoặc 12 chữ số.',
                              ),
                            ]),
                            const SectionHeading('Thông tin liên hệ'),
                            _group([
                              _field(
                                icon: Icons.phone_outlined,
                                label: 'Số điện thoại *',
                                hint: 'Nhập số điện thoại',
                                controller: phone,
                                keyboard: TextInputType.phone,
                                validator: (value) =>
                                    RegExp(r'^0\d{9}$')
                                        .hasMatch(localPhone(value ?? ''))
                                    ? null
                                    : 'Số điện thoại không hợp lệ.',
                              ),
                              _field(
                                icon: Icons.location_on_outlined,
                                label: 'Địa chỉ thường trú',
                                hint: 'Nhập địa chỉ',
                                controller: address,
                                keyboard: TextInputType.streetAddress,
                                capitalization: TextCapitalization.sentences,
                                maxLength: 500,
                                multiLine: true,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                child: Row(
                                  children: [
                                    const IconTile(
                                      Icons.alternate_email_rounded,
                                      size: 36,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Email đăng nhập',
                                            style: AppText.small.copyWith(
                                              fontSize: 12,
                                              color: AppColors.brandSlate,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            widget.store.user?.email ?? '',
                                            style: AppText.body.copyWith(
                                              color: AppColors.brandSlate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.lock_outline_rounded,
                                      color: AppColors.muted,
                                      size: 17,
                                      semanticLabel: 'Chỉ xem',
                                    ),
                                  ],
                                ),
                              ),
                            ]),
                            if (error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Text(
                                  error!,
                                  style: AppText.body.copyWith(
                                    color: AppColors.attention,
                                  ),
                                ),
                              ),
                            if (conflict)
                              TextButton(
                                onPressed: saving ? null : reload,
                                child: const Text('Tải hồ sơ mới'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: AppButton(
                    widget.onboarding ? 'Hoàn tất hồ sơ' : 'Lưu thay đổi',
                    loading: saving,
                    icon: Icons.check_rounded,
                    onPressed: conflict ? null : save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _group(List<Widget> children) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 2),
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0)
            const Divider(height: 1, indent: 48, color: AppColors.border),
          child,
        ],
      ],
    ),
  );

  Widget _field({
    required IconData icon,
    required String label,
    required String hint,
    required TextEditingController controller,
    FormFieldValidator<String>? validator,
    VoidCallback? onTap,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
    IconData? trailing,
    int? maxLength,
    bool multiLine = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        IconTile(icon, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: controller,
            enabled: !saving,
            readOnly: onTap != null,
            onTap: onTap,
            keyboardType: keyboard,
            textCapitalization: capitalization,
            textInputAction: multiLine
                ? TextInputAction.done
                : TextInputAction.next,
            maxLines: multiLine ? null : 1,
            maxLength: maxLength,
            style: AppText.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
            validator: validator,
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              labelText: label,
              hintText: hint,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              floatingLabelStyle: WidgetStateTextStyle.resolveWith(
                (states) => TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: states.contains(WidgetState.focused)
                      ? AppColors.blue
                      : AppColors.brandSlate,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              counterText: '',
              errorMaxLines: 3,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.blue, width: 1.6),
              ),
              errorBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.attention),
              ),
              focusedErrorBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.attention, width: 1.6),
              ),
              suffixIconConstraints: const BoxConstraints(minWidth: 24),
              suffixIcon: trailing == null
                  ? null
                  : Icon(trailing, color: AppColors.blue, size: 22),
            ),
          ),
        ),
      ],
    ),
  );
}
