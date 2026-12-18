import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../config/app_brand.dart';

/// Mirrors the public navbar's PortalBrand. The ticket keeps its compact mark.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) return _ticketMark();

    return Semantics(
      image: true,
      label: 'Bệnh viện Phụ sản Tâm An. ${AppBrand.slogan}',
      excludeSemantics: true,
      child: FittedBox(
        alignment: Alignment.centerLeft,
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              AppBrand.navbarSymbol,
              width: 56 * 185 / 192,
              height: 56,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 14),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'TÂM AN',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 26,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.04,
                        color: AppColors.blue,
                      ),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'HOSPITAL',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .88,
                        color: AppColors.brandAmber,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    text: AppBrand.sloganLead,
                    children: [
                      TextSpan(
                        text: AppBrand.sloganAccent,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandAmber,
                        ),
                      ),
                    ],
                  ),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.2,
                    letterSpacing: -.135,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandSlate,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ticketMark() => Row(
    children: [
      Image.asset(
        AppBrand.symbol,
        width: 38,
        height: 42,
        fit: BoxFit.contain,
        semanticLabel: 'Bệnh viện Phụ sản Tâm An',
      ),
      const SizedBox(width: 10),
      const Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'TÂM AN',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.blue,
                ),
              ),
              TextSpan(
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
      ),
    ],
  );
}
