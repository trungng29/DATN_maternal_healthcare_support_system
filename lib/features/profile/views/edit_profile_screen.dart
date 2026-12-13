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
  bool get conflict => vm.conflict;
  bool showNationalId = false;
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
    phone.text = patient?.phone ?? '';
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
    if (saving || !form.currentState!.validate()) return;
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
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: form,
              onChanged: () {
                if (!dirty) setState(() => dirty = true);
              },
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  if (widget.onboarding) ...[
                    const Text(
                      'Thêm thông tin để phòng khám xác định đúng hồ sơ của bạn.',
                      style: AppText.body,
                    ),
                    const SizedBox(height: 18),
                  ],
                  TextFormField(
                    controller: name,
                    enabled: !saving,
                    textInputAction: TextInputAction.next,
                    maxLength: 150,
                    decoration: const InputDecoration(labelText: 'Họ và tên *'),
                    validator: (value) => (value?.trim().length ?? 0) >= 2
                        ? null
                        : 'Họ và tên cần ít nhất 2 ký tự.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: birthdayText,
                    readOnly: true,
                    enabled: !saving,
                    onTap: pickBirthday,
                    decoration: const InputDecoration(
                      labelText: 'Ngày sinh *',
                      suffixIcon: Icon(Icons.calendar_month_outlined),
                    ),
                    validator: (_) =>
                        birthday == null ? 'Vui lòng chọn ngày sinh.' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: phone,
                    enabled: !saving,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại *',
                      hintText: '0901234567 hoặc +84901234567',
                    ),
                    validator: (value) =>
                        RegExp(
                          r'^(0\d{9}|\+84\d{9})$',
                        ).hasMatch((value ?? '').replaceAll(RegExp(r'\s+'), ''))
                        ? null
                        : 'Số điện thoại không hợp lệ.',
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: address,
                    enabled: !saving,
                    maxLength: 500,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Địa chỉ'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: widget.store.user?.email ?? '',
                    enabled: false,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: nationalId,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    obscureText: !showNationalId,
                    decoration: InputDecoration(
                      labelText: 'CCCD/CMND (không bắt buộc)',
                      suffixIcon: IconButton(
                        tooltip: showNationalId
                            ? 'Ẩn CCCD/CMND'
                            : 'Hiện CCCD/CMND',
                        onPressed: () =>
                            setState(() => showNationalId = !showNationalId),
                        icon: Icon(
                          showNationalId
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ||
                            RegExp(r'^(\d{9}|\d{12})$').hasMatch(value!.trim())
                        ? null
                        : 'CCCD/CMND cần 9 hoặc 12 chữ số.',
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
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
                  const SizedBox(height: 24),
                  AppButton(
                    widget.onboarding ? 'Hoàn tất hồ sơ' : 'Lưu thay đổi',
                    loading: saving,
                    onPressed: conflict ? null : save,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
