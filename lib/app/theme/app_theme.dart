import 'package:flutter/material.dart';

import 'website_colors.dart';

class AppColors {
  static const bg = WebsiteColors.bg;
  static const surface = WebsiteColors.surface;
  static const surfaceSoft = Color(0xFFF8FAFC);
  static const ink = WebsiteColors.ink;
  static const muted = WebsiteColors.muted;
  static const border = WebsiteColors.border;
  static const blue = WebsiteColors.deep;
  static const brandAmber = Color(0xFFE67E22);
  static const brandSlate = Color(0xFF475569);
  static const accent = WebsiteColors.accent;
  static const blueSoft = WebsiteColors.accentSoft;
  static const green = WebsiteColors.success;
  static const greenSoft = WebsiteColors.successSoft;
  static const orange = Color(0xFFB36B16);
  static const orangeSoft = Color(0xFFFFF2DC);
  static const attention = WebsiteColors.deep;
}

ThemeData buildTheme() {
  // Define the scheme before ThemeData derives defaults for other components.
  // The mobile color policy also applies to errors and destructive actions.
  const scheme = ColorScheme.light(
    surface: AppColors.surface,
    primary: AppColors.blue,
    onPrimary: Colors.white,
    primaryContainer: AppColors.blueSoft,
    onPrimaryContainer: AppColors.ink,
    primaryFixed: AppColors.blueSoft,
    primaryFixedDim: AppColors.blueSoft,
    onPrimaryFixed: AppColors.ink,
    onPrimaryFixedVariant: AppColors.blue,
    secondary: AppColors.accent,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.blueSoft,
    onSecondaryContainer: AppColors.blue,
    secondaryFixed: AppColors.blueSoft,
    secondaryFixedDim: AppColors.blueSoft,
    onSecondaryFixed: AppColors.ink,
    onSecondaryFixedVariant: AppColors.blue,
    tertiary: AppColors.blue,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.blueSoft,
    onTertiaryContainer: AppColors.ink,
    tertiaryFixed: AppColors.blueSoft,
    tertiaryFixedDim: AppColors.blueSoft,
    onTertiaryFixed: AppColors.ink,
    onTertiaryFixedVariant: AppColors.blue,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surfaceSoft,
    surfaceContainerHigh: AppColors.surface,
    surfaceContainerHighest: AppColors.blueSoft,
    surfaceDim: AppColors.bg,
    surfaceBright: AppColors.surface,
    surfaceTint: AppColors.blue,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.surface,
    inversePrimary: AppColors.blueSoft,
    shadow: Colors.black,
    scrim: Colors.black,
    error: AppColors.attention,
    onError: Colors.white,
    errorContainer: AppColors.blueSoft,
    onErrorContainer: AppColors.ink,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    fontFamily: 'BeVietnamPro',
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    primaryColor: AppColors.blue,
    primaryColorLight: AppColors.blueSoft,
    primaryColorDark: AppColors.blue,
    tabBarTheme: const TabBarThemeData(indicatorColor: AppColors.blue),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.blue,
      linearTrackColor: AppColors.blueSoft,
      circularTrackColor: AppColors.blueSoft,
      refreshBackgroundColor: AppColors.surface,
      stopIndicatorColor: AppColors.blue,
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
      titleTextStyle: AppText.section,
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
        borderSide: const BorderSide(color: AppColors.attention),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.attention, width: 1.6),
      ),
      errorStyle: const TextStyle(color: AppColors.attention),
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
    fontSize: 14,
    height: 1.55,
    color: AppColors.ink,
  );
  static const small = TextStyle(
    fontSize: 13,
    height: 1.45,
    color: AppColors.muted,
  );
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
}
