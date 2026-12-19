import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../../../core/viewmodels/view_model.dart';
import '../widgets/patient_avatar.dart';
import '../widgets/profile_completion_card.dart';
import '../../auth/views/password_screen.dart';
import 'contacts_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.onEdit,
    required this.onNotifications,
  });
  final AppStore store;
  final VoidCallback onEdit, onNotifications;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppStore get store => widget.store;
  bool updating = false;
  Future<bool> confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Quay lại'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> avatar() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn ảnh từ thư viện'),
              onTap: () => Navigator.pop(ctx, 'pick'),
            ),
            if (store.profile.avatarBytes != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Xóa ảnh đại diện'),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'remove' &&
        !await confirm(
          'Xóa ảnh đại diện?',
          'Ảnh hiện tại sẽ được thay bằng chữ viết tắt tên của bạn.',
          'Xóa ảnh',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => updating = true);
    try {
      final file = action == 'pick'
          ? await ImagePicker().pickImage(
              source: ImageSource.gallery,
              maxHeight: 1200,
              maxWidth: 1200,
              imageQuality: 90,
              requestFullMetadata: false,
            )
          : null;
      if (!mounted || action == 'pick' && file == null) return;
      final bytes = await file?.readAsBytes();
      if (!mounted) return;
      await store.dependencies.patients.updateAvatar(bytes);
      if (!mounted) return;
      await store.profile.loadAvatar();
      if (mounted) {
        showAppMessage(
          context,
          store.profile.avatarError ?? 'Đã cập nhật ảnh đại diện.',
        );
      }
    } catch (e) {
      if (mounted) showAppMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => updating = false);
    }
  }

  void contacts() => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => ContactsScreen(store: store)),
  );
  @override
  Widget build(BuildContext context) {
    final p = store.patient!;
    final first = p.contacts.firstOrNull;
    return AppRefreshIndicator(
      onRefresh: () async {
        await store.profile.refresh();
        if (mounted && store.profile.refreshError != null) {
          showAppMessage(this.context, store.profile.refreshError!);
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Row(
            children: [
              const Expanded(child: Text('Cá nhân', style: AppText.pageTitle)),
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: widget.onNotifications,
                badge: store.notificationsVm.unreadCount,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Panel(
            color: AppColors.blue,
            borderColor: AppColors.blue,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 21),
            radius: 22,
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Đổi ảnh đại diện',
                  child: InkWell(
                    onTap: updating ? null : avatar,
                    borderRadius: BorderRadius.circular(42),
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: PatientAvatar(
                            patient: p,
                            bytes: store.profile.avatarBytes,
                            radius: 32,
                            initialsStyle: AppText.section.copyWith(
                              color: AppColors.blue,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.surface,
                            child: updating
                                ? const SizedBox.square(
                                    dimension: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.photo_camera_outlined,
                                    color: AppColors.blue,
                                    size: 17,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: AppText.section.copyWith(
                          color: AppColors.surface,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        store.user!.email,
                        style: AppText.small.copyWith(color: AppColors.surface),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (p.profileStatus != 'COMPLETE') ...[
            const SizedBox(height: 14),
            ProfileCompletionCard(patient: p),
          ],
          SectionHeading(
            'Thông tin cá nhân',
            action: 'Chỉnh sửa',
            onAction: widget.onEdit,
          ),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoPair('Ngày sinh', formatDate(p.dateOfBirth)),
                const Divider(color: AppColors.border, height: 8),
                InfoPair('Điện thoại', displayPhone(p.phone)),
                const Divider(color: AppColors.border, height: 8),
                InfoPair('CCCD/CMND', p.identityLabel),
                const Divider(color: AppColors.border, height: 16),
                const Text('Địa chỉ thường trú', style: AppText.small),
                const SizedBox(height: 5),
                Text(
                  p.address.isEmpty ? 'Chưa cập nhật' : p.address,
                  style: AppText.label,
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
          const SectionHeading('Liên hệ khẩn cấp'),
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 5,
              ),
              leading: const IconTile(Icons.contact_phone_outlined),
              title: Text(
                first == null ? 'Thêm người liên hệ' : first.name,
                style: AppText.cardTitle,
              ),
              subtitle: first == null
                  ? null
                  : Text(
                      '${first.relationship} · ${displayPhone(first.phone)}',
                      style: AppText.small,
                    ),
              trailing: const Icon(Icons.chevron_right),
              onTap: contacts,
            ),
          ),
          const SectionHeading('Tài khoản'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _row(
                  Icons.lock_outline,
                  'Đổi mật khẩu',
                  () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PasswordScreen(store: store),
                    ),
                  ),
                ),
                const Divider(indent: 62, height: 1, color: AppColors.border),
                _row(Icons.logout, 'Đăng xuất', () async {
                  if (await confirm(
                        'Đăng xuất?',
                        'Bạn có thể đăng nhập lại để tiếp tục xem thông tin khám.',
                        'Đăng xuất',
                      ) &&
                      mounted) {
                    await store.logout();
                  }
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String title, VoidCallback onTap) => ListTile(
    leading: Icon(icon, color: AppColors.blue),
    title: Text(title, style: AppText.label),
    trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
    onTap: onTap,
  );
}
