import 'package:flutter/material.dart';

/// ============================================================================
/// Medi-Bot Design Tokens
/// ----------------------------------------------------------------------------
/// Single source of truth for colors, spacing, radii, and text styles.
/// Every screen should reference these instead of hardcoding values.
///
/// Usage:
///   color: AppColors.primary
///   borderRadius: BorderRadius.circular(AppRadius.lg)
///   padding: EdgeInsets.all(AppSpacing.md)
///   style: AppText.titleLg
/// ============================================================================

class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF155DFC); // single accent
  static const Color primaryDark = Color(0xFF0C447C);
  static const Color primaryTint = Color(0xFFE6F1FB); // light fill for icon chips

  // Ink / text
  static const Color ink = Color(0xFF141718); // headings, strong text
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF616161);
  static const Color textMuted = Color(0xFF9AA0AB);
  static const Color textHint = Color(0xFFC2C3CB);

  // Surfaces
  static const Color bg = Color(0xFFF7F8FA); // page background
  static const Color surface = Colors.white; // cards, inputs
  static const Color surfaceAlt = Color(0xFFF5F5F5); // subtle fills

  // Borders
  static const Color border = Color(0xFFE1E1E1);
  static const Color borderStrong = Color(0xFFD9D9D9);

  // Semantic
  static const Color success = Color(0xFF1D9E75);
  static const Color successTint = Color(0xFFE1F5EE);
  static const Color warning = Color(0xFFEF9F27);
  static const Color warningTint = Color(0xFFFAEEDA);
  static const Color danger = Color(0xFFE24B4A);
  static const Color dangerTint = Color(0xFFFCEBEB);
}

class AppRadius {
  AppRadius._();
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double pill = 100.0;
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
}

/// Text styles. Urbanist for UI/body, Poppins for display headings.
/// All weights map to bundled font files (see pubspec.yaml).
class AppText {
  AppText._();

  static const String _ui = 'Urbanist';
  static const String _display = 'Poppins';

  // Display / headings (Poppins)
  static const TextStyle displayLg = TextStyle(
    fontFamily: _display,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.25,
  );

  static const TextStyle displayMd = TextStyle(
    fontFamily: _display,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.3,
  );

  // Titles (Urbanist)
  static const TextStyle titleLg = TextStyle(
    fontFamily: _ui,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // Body (Urbanist)
  static const TextStyle body = TextStyle(
    fontFamily: _ui,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: _ui,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  // Labels / captions
  static const TextStyle label = TextStyle(
    fontFamily: _ui,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: _ui,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  // Button text
  static const TextStyle button = TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.0,
  );
}

/// App-wide ThemeData. Sets Urbanist as the default font once so individual
/// widgets don't need to declare fontFamily on every Text.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Urbanist',
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
      ),
    );

    return base.copyWith(
      // Inputs — one consistent style for the whole app
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(
          fontFamily: 'Urbanist',
          color: AppColors.textHint,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      // Default elevated button matches PrimaryButton styling
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppText.button,
        ),
      ),
    );
  }
}
