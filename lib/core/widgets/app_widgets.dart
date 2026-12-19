import 'package:flutter/material.dart';
import 'package:maternal_health_care/models.dart';
import 'package:maternal_health_care/app/theme/app_theme.dart';

/// One explicit palette for pull-to-refresh, independent of framework defaults.
class AppRefreshIndicator extends RefreshIndicator {
  const AppRefreshIndicator({
    super.key,
    required super.child,
    required super.onRefresh,
  }) : super(color: AppColors.blue, backgroundColor: AppColors.surface);
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(17),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.radius = 18,
    this.shadow = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: borderColor),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow
          ? const [
              BoxShadow(
                color: Color(0x0B123B5D),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ]
          : null,
    ),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.secondary = false,
    this.danger = false,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  final bool danger;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final foreground = danger
        ? AppColors.attention
        : secondary
        ? AppColors.ink
        : Colors.white;
    final background = danger
        ? AppColors.blueSoft
        : secondary
        ? Colors.white
        : AppColors.blue;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          elevation: 0,
          shadowColor: AppColors.blue.withValues(alpha: .20),
          foregroundColor: foreground,
          backgroundColor: background,
          side: BorderSide(
            color: secondary
                ? AppColors.border
                : danger
                ? AppColors.blueSoft
                : AppColors.blue,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFamily: 'BeVietnamPro',
          ),
        ),
        child: loading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = 'info'});
  final String label;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      'success' => (AppColors.greenSoft, AppColors.green),
      'warning' => (AppColors.orangeSoft, AppColors.orange),
      'danger' => (AppColors.blueSoft, AppColors.attention),
      _ => (AppColors.blueSoft, AppColors.blue),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
        maxLines: 1,
      ),
    );
  }
}

String appointmentTone(Appointment item) => switch (item.status) {
  AppointmentStatus.booked => 'success',
  AppointmentStatus.reassignmentRequired => 'warning',
  AppointmentStatus.checkedIn || AppointmentStatus.inClinicalCare => 'info',
  AppointmentStatus.completed => 'success',
  AppointmentStatus.cancelled || AppointmentStatus.noShow => 'danger',
  AppointmentStatus.unknown => 'info',
};

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 15, bottom: 9),
    child: Row(
      children: [
        Expanded(child: Text(title, style: AppText.section)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action!,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(
    this.title, {
    super.key,
    this.subtitle,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 19, bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.pageTitle),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: AppText.small),
              ],
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}

class IconAction extends StatelessWidget {
  const IconAction(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.badge = 0,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final int badge;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      SizedBox(
        width: 44,
        height: 44,
        child: IconButton(
          tooltip: label,
          onPressed: onPressed,
          icon: Icon(icon, size: 21),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      if (badge > 0)
        Positioned(
          right: 3,
          top: 2,
          child: Container(
            constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.attention,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Text(
              '$badge',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
    ],
  );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.danger = false, this.size = 38});
  final IconData icon;
  final bool danger;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.blueSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      icon,
      size: size * .5,
      color: danger ? AppColors.attention : AppColors.blue,
    ),
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage(
    this.title,
    this.description, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.action,
    this.onAction,
    this.footer,
  });
  final String title;
  final String description;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            children: [
              IconTile(icon, size: 58),
              const SizedBox(height: 15),
              Text(title, style: AppText.section, textAlign: TextAlign.center),
              const SizedBox(height: 7),
              Text(
                description,
                style: AppText.small,
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: 18),
                AppButton(action!, onPressed: onAction),
              ],
            ],
          ),
        ),
        ?footer,
      ],
    ),
  );
}

class InfoPair extends StatelessWidget {
  const InfoPair(this.label, this.value, {super.key});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AppText.small)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: AppText.body.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    ),
  );
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3});
  final int count;
  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      count,
      (index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 120,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 170,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

class ErrorCard extends StatelessWidget {
  const ErrorCard(
    this.message, {
    super.key,
    required this.onRetry,
    this.footer,
  });
  final String message;
  final VoidCallback onRetry;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.blueSoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: AppText.body),
        const SizedBox(height: 12),
        AppButton('Thử lại', secondary: true, onPressed: onRetry),
        if (footer != null) ...[
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: footer!),
        ],
      ],
    ),
  );
}
