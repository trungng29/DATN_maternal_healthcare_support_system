import 'package:flutter/material.dart';

import 'app_data.dart';

class AppColors {
  static const bg = Color(0xFFF1F8FD);
  static const surface = Colors.white;
  static const surfaceSoft = Color(0xFFF8FBFE);
  static const ink = Color(0xFF123B5D);
  static const muted = Color(0xFF607C95);
  static const border = Color(0xFFD4E5F2);
  static const blue = Color(0xFF075CB9);
  static const blueSoft = Color(0xFFDCEEFF);
  static const green = Color(0xFF1D9A6C);
  static const greenSoft = Color(0xFFE0F7EA);
  static const orange = Color(0xFFB36B16);
  static const orangeSoft = Color(0xFFFFF2DC);
  static const red = Color(0xFFD34B4B);
  static const redSoft = Color(0xFFFDE9E7);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'BeVietnamPro',
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      surface: AppColors.surface,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'BeVietnamPro',
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.blue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
    ),
  );
}

class AppText {
  static const pageTitle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -.65,
    color: AppColors.ink,
  );
  static const section = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.ink,
  );
  static const cardTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 13,
    height: 1.55,
    color: AppColors.ink,
  );
  static const small = TextStyle(
    fontSize: 11,
    height: 1.45,
    color: AppColors.muted,
  );
  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(17),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.radius = 18,
    this.shadow = true,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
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
    child: child,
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
        ? AppColors.red
        : secondary
        ? AppColors.ink
        : Colors.white;
    final background = danger
        ? AppColors.redSoft
        : secondary
        ? Colors.white
        : AppColors.blue;
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          elevation: secondary || danger ? 0 : 3,
          shadowColor: AppColors.blue.withValues(alpha: .20),
          foregroundColor: foreground,
          backgroundColor: background,
          side: BorderSide(
            color: secondary
                ? AppColors.border
                : danger
                ? AppColors.redSoft
                : AppColors.blue,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(
            fontSize: 12,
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
      'danger' => (AppColors.redSoft, AppColors.red),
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
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
        maxLines: 1,
      ),
    );
  }
}

String appointmentTone(Appointment item) => switch (item.status) {
  AppointmentStatus.confirmed => 'success',
  AppointmentStatus.waitingCheckIn => 'info',
  AppointmentStatus.completed => 'success',
  AppointmentStatus.cancelled => 'danger',
};

String invoiceTone(Invoice item) => switch (item.status) {
  InvoiceStatus.unpaid => 'warning',
  InvoiceStatus.paid => 'success',
  InvoiceStatus.cancelled => 'danger',
};

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 25, bottom: 12),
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
              color: AppColors.red,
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
      color: danger ? AppColors.redSoft : AppColors.blueSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      icon,
      size: size * .5,
      color: danger ? AppColors.red : AppColors.blue,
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
  });
  final String title;
  final String description;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Panel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          IconTile(icon, size: 58),
          const SizedBox(height: 15),
          Text(title, style: AppText.section, textAlign: TextAlign.center),
          const SizedBox(height: 7),
          Text(description, style: AppText.small, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 18),
            AppButton(action!, onPressed: onAction),
          ],
        ],
      ),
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
        Flexible(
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
