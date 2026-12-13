import 'package:flutter/material.dart';

import '../widgets/patient_avatar.dart';

import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/api/api_client.dart';
import 'package:maternal_health_care/queue_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.onEdit,
    required this.onNotifications,
  });
  final AppStore store;
  final VoidCallback onEdit;
  final VoidCallback onNotifications;
  Future<void> logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text(
          'Bạn có thể đăng nhập lại để tiếp tục xem thông tin khám.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed == true) await store.logout();
  }

  @override
  Widget build(BuildContext context) {
    final patient = store.patient!;
    return AppRefreshIndicator(
      onRefresh: () async {
        try {
          await Future.wait([
            store.reloadPatient(),
            store.profile.loadAvatar(),
          ]);
        } catch (error) {
          if (context.mounted) {
            showAppMessage(
              context,
              error is ApiException
                  ? error.message
                  : 'Chưa tải được hồ sơ. Vui lòng thử lại.',
            );
          }
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
        children: [
          PageHeading(
            'Cá nhân',
            subtitle: 'Quản lý thông tin của bạn',
            actions: [
              IconAction(
                Icons.notifications_none,
                label: 'Mở thông báo',
                onPressed: onNotifications,
                badge: store.notificationsVm.unreadCount,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: PatientAvatar(
              patient: patient,
              bytes: store.profile.avatarBytes,
              radius: 38,
              initialsStyle: AppText.pageTitle,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            patient.name,
            textAlign: TextAlign.center,
            style: AppText.section,
          ),
          const SizedBox(height: 5),
          Text(
            store.user!.email,
            textAlign: TextAlign.center,
            style: AppText.small,
          ),
          const SizedBox(height: 22),
          ProfileCompletionCard(patient: patient),
          const SizedBox(height: 18),
          Panel(
            child: Column(
              children: [
                InfoPair('Ngày sinh', formatDate(patient.dateOfBirth)),
                InfoPair('Điện thoại', patient.phone),
                InfoPair(
                  'Địa chỉ',
                  patient.address.isEmpty ? 'Chưa cập nhật' : patient.address,
                ),
                InfoPair(
                  'CCCD/CMND',
                  patient.nationalIdMasked ?? 'Chưa cập nhật',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Panel(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const IconTile(Icons.person_outline, size: 31),
                    title: const Text(
                      'Thông tin cá nhân',
                      style: AppText.label,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onEdit,
                  ),
                  const Divider(height: 1, indent: 58, color: AppColors.border),
                  ListTile(
                    leading: const IconTile(Icons.notifications_none, size: 31),
                    title: const Text('Thông báo', style: AppText.label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onNotifications,
                  ),
                  const Divider(height: 1, indent: 58, color: AppColors.border),
                  ListTile(
                    leading: const IconTile(
                      Icons.logout,
                      danger: true,
                      size: 31,
                    ),
                    title: Text(
                      'Đăng xuất',
                      style: AppText.label.copyWith(color: AppColors.attention),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => logout(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
