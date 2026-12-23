import 'package:flutter/material.dart';

/// Flat solid colours only — no gradients anywhere in the app.
/// Depth comes from shadows, spacing and typography.
///
/// Approved Day 5 design: white/light theme with emerald green and
/// royal blue accents, red LIVE pills and amber stars.
class AppColors {
  AppColors._();

  /// Very light grey-green page background; cards sit on it in white.
  static const Color background = Color(0xFFF6F8F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFEDF2EF);
  static const Color cardBorder = Color(0xFFE1EAE4);

  /// Emerald green — primary accent (Watch Live, live status, CTAs).
  static const Color accent = Color(0xFF059669);
  static const Color accentDark = Color(0xFF065F46);
  static const Color accentSoft = Color(0xFFDCF3E7);

  /// Royal blue — secondary accent (Matches, competition hero).
  static const Color royal = Color(0xFF1D4ED8);
  static const Color royalDark = Color(0xFF1E3A8A);
  static const Color royalSoft = Color(0xFFE2EAFC);

  static const Color live = Color(0xFFE11D2E);
  static const Color liveSoft = Color(0xFFFDE3E5);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0xFFFEF0D7);

  static const Color textPrimary = Color(0xFF0F1F2E);
  static const Color textSecondary = Color(0xFF4E6376);
  static const Color textMuted = Color(0xFF7A8FA3);

  /// Text/icons sitting on a solid accent, royal or live fill.
  static const Color onAccent = Color(0xFFFFFFFF);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.accent,
        secondary: AppColors.royal,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        prefixIconColor: AppColors.textMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accentSoft,
        elevation: 8,
        shadowColor: const Color(0x1A0F1F2E),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? AppColors.accentDark
                : AppColors.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.accentDark
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Shared card decoration: white surface, thin light border and a
/// soft subtle shadow.
BoxDecoration cardDecoration({double radius = 18}) {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.cardBorder),
    boxShadow: const [
      BoxShadow(color: Color(0x140F1F2E), blurRadius: 16, offset: Offset(0, 6)),
    ],
  );
}
