import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../config/app_brand.dart';

/// Uses the original public website asset and wording, without redrawing the logo.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(
        AppBrand.symbol,
        width: compact ? 38 : 58,
        height: compact ? 42 : 62,
        fit: BoxFit.contain,
        semanticLabel: 'Bệnh viện Phụ sản Tâm An',
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'TÂM AN',
                    style: TextStyle(
                      fontSize: compact ? 17 : 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.blue,
                    ),
                  ),
                  const TextSpan(
                    text: '  HOSPITAL',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (!compact)
              const Text(
                AppBrand.slogan,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
