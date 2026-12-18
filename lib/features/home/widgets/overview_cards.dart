import 'package:flutter/material.dart';

import '../../../design.dart';
import '../../../models.dart';
import '../models/home_overview.dart';

class OverviewHeader extends StatelessWidget {
  const OverviewHeader(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final heading = Text(title, style: AppText.section);
    final link = TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Text(
        action ?? '',
        style: AppText.label.copyWith(color: AppColors.blue),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(
        top: action == null ? 18 : 5,
        bottom: action == null ? 10 : 2,
      ),
      child: action == null
          ? heading
          : MediaQuery.textScalerOf(context).scale(14) > 18
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, link],
            )
          : Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: 6),
                Flexible(
                  fit: FlexFit.loose,
                  child: Align(alignment: Alignment.centerRight, child: link),
                ),
              ],
            ),
    );
  }
}

class OverviewHero extends StatelessWidget {
  const OverviewHero({
    super.key,
    required this.icon,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    this.details = '',
    this.called = false,
  });
  final IconData icon;
  final String label, title, subtitle, details, action;
  final VoidCallback onTap;
  final bool called;

  @override
  Widget build(BuildContext context) {
    final foreground = called ? AppColors.orangeSoft : AppColors.surface;
    final detailStyle = AppText.body.copyWith(
      color: AppColors.surface,
      height: 1.4,
      fontSize: 13,
    );
    return Panel(
      color: AppColors.blue,
      borderColor: AppColors.blue,
      padding: EdgeInsets.zero,
      radius: 21,
      child: Stack(
        children: [
          Positioned(
            top: 18,
            right: 2,
            child: ExcludeSemantics(
              child: Transform.rotate(
                angle: .21,
                child: Icon(
                  icon,
                  size: 90,
                  color: AppColors.surface.withValues(alpha: .085),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: foreground),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.label.copyWith(color: foreground),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: AppText.pageTitle.copyWith(
                    fontSize: called ? 25 : 22,
                    color: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 5),
                Text(subtitle, style: detailStyle),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(details, style: detailStyle),
                ],
                const SizedBox(height: 15),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.blue,
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onPressed: onTap,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          action,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OverviewRow extends StatelessWidget {
  const OverviewRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.warning = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool warning;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        child: Row(
          children: [
            IconTile(icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.cardTitle),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppText.small.copyWith(
                      color: warning ? AppColors.blue : AppColors.brandSlate,
                      fontSize: 12.5,
                      fontWeight: warning ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
          ],
        ),
      ),
    ),
  );
}

class VisitProgress extends StatelessWidget {
  const VisitProgress(this.overview, {super.key});
  final HomeOverview overview;

  @override
  Widget build(BuildContext context) {
    final events = overview.progress;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(left: 14),
                  width: 1,
                  height: 12,
                  color: AppColors.border,
                ),
              ),
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: i == 0
                      ? AppColors.greenSoft
                      : AppColors.blueSoft,
                  child: Icon(
                    i == 0 ? Icons.check : Icons.confirmation_number_outlined,
                    size: 16,
                    color: i == 0 ? AppColors.green : AppColors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(events[i].label, style: AppText.label)),
                if (events[i].time case final time?) ...[
                  const SizedBox(width: 8),
                  Text(formatTime(clinicTime(time)), style: AppText.small),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
