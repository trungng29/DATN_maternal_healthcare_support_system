import 'package:flutter/material.dart';
import 'package:maternal_health_care/design.dart';

/// Presentation only. These previews never call staff APIs or modify AppStore.
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder(this.description, {super.key});
  final String description;
  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.blueSoft,
    shadow: false,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.construction_outlined,
          color: AppColors.blue,
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bản xem trước', style: AppText.cardTitle),
              const SizedBox(height: 5),
              Text(description, style: AppText.small),
            ],
          ),
        ),
      ],
    ),
  );
}
