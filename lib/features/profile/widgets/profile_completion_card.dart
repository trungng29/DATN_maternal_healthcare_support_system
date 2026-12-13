import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

class ProfileCompletionCard extends StatelessWidget {
  const ProfileCompletionCard({super.key, required this.patient});
  final Patient patient;
  @override
  Widget build(BuildContext context) {
    final complete = patient.profileStatus == 'COMPLETE';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Hoàn thiện hồ sơ', style: AppText.small),
              ),
              Text(
                complete ? 'Đã hoàn thiện' : 'Chờ cập nhật',
                style: AppText.label.copyWith(color: AppColors.blue),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: complete ? AppColors.blue : AppColors.blueSoft,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Bạn có thể cập nhật thông tin cá nhân bất cứ lúc nào.',
            style: AppText.body,
          ),
        ],
      ),
    );
  }
}
