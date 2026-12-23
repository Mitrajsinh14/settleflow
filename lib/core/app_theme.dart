import 'package:flutter/material.dart';

/// Design tokens for SettleFlow — a calm, high-contrast fintech ledger theme.
/// Avoids generic neon/gradient defaults in favor of crisp hairline borders,
/// generous whitespace, and tabular numerals for aligned currency columns.
abstract final class AppColors {
  // Brand / primary accent (Deep Forest Emerald)
  static const Color primary = Color(0xFF0D6B53);
  static const Color primaryLight = Color(0xFF15876A);
  static const Color primarySoft = Color(0xFFE6F4EF);
  static const Color primarySoftDark = Color(0xFF112F27);

  // Semantic financial states
  static const Color owedToYou = Color(0xFF0F7A5A);
  static const Color owedToYouSoft = Color(0xFFE6F4EF);
  static const Color owedToYouDark = Color(0xFF45C49B);
  static const Color owedToYouSoftDark = Color(0xFF123027);

  static const Color youOwe = Color(0xFFC23B32);
  static const Color youOweSoft = Color(0xFFFCECEB);
  static const Color youOweDark = Color(0xFFFF7A70);
  static const Color youOweSoftDark = Color(0xFF361918);

  static const Color warning = Color(0xFFB86E00);
  static const Color warningSoft = Color(0xFFFEF4E2);
  static const Color warningDark = Color(0xFFF5B546);

  // Light surfaces & ink
  static const Color lightCanvas = Color(0xFFF6F7F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF0F2F5);
  static const Color lightBorder = Color(0xFFE4E7EC);
  static const Color lightInk = Color(0xFF101828);
  static const Color lightInkSecondary = Color(0xFF475467);
  static const Color lightInkMuted = Color(0xFF667085);

  // Dark surfaces & ink
  static const Color darkCanvas = Color(0xFF0D1117);
  static const Color darkSurface = Color(0xFF151B23);
  static const Color darkSurfaceAlt = Color(0xFF1D2530);
  static const Color darkBorder = Color(0xFF28313E);
  static const Color darkInk = Color(0xFFF0F3F6);
  static const Color darkInkSecondary = Color(0xFF9EAAB8);
  static const Color darkInkMuted = Color(0xFF7D8896);

  // Distinct muted avatar palette
  static const List<Color> avatarPalette = [
    Color(0xFF0D6B53),
    Color(0xFF2F5D8A),
    Color(0xFF8A4B2F),
    Color(0xFF5B4B8A),
    Color(0xFF1F6E7A),
    Color(0xFF9E3A4D),
    Color(0xFF4A6B2C),
    Color(0xFF7A5914),
  ];
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 28;
}

abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// Extension for quick access to semantic ledger colors in light/dark modes.
class LedgerThemeExtension extends ThemeExtension<LedgerThemeExtension> {
  const LedgerThemeExtension({
    required this.positive,
    required this.positiveSoft,
    required this.negative,
    required this.negativeSoft,
    required this.warning,
    required this.warningSoft,
    required this.surfaceAlt,
    required this.border,
    required this.inkSecondary,
    required this.inkMuted,
  });

  final Color positive;
  final Color positiveSoft;
  final Color negative;
  final Color negativeSoft;
  final Color warning;
  final Color warningSoft;
  final Color surfaceAlt;
  final Color border;
  final Color inkSecondary;
  final Color inkMuted;

  static const light = LedgerThemeExtension(
    positive: AppColors.owedToYou,
    positiveSoft: AppColors.owedToYouSoft,
    negative: AppColors.youOwe,
    negativeSoft: AppColors.youOweSoft,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoft,
    surfaceAlt: AppColors.lightSurfaceAlt,
    border: AppColors.lightBorder,
    inkSecondary: AppColors.lightInkSecondary,
    inkMuted: AppColors.lightInkMuted,
  );

  static const dark = LedgerThemeExtension(
    positive: AppColors.owedToYouDark,
    positiveSoft: AppColors.owedToYouSoftDark,
    negative: AppColors.youOweDark,
    negativeSoft: AppColors.youOweSoftDark,
    warning: AppColors.warningDark,
    warningSoft: Color(0xFF332610),
    surfaceAlt: AppColors.darkSurfaceAlt,
    border: AppColors.darkBorder,
    inkSecondary: AppColors.darkInkSecondary,
    inkMuted: AppColors.darkInkMuted,
  );

  @override
  LedgerThemeExtension copyWith({
    Color? positive,
    Color? positiveSoft,
    Color? negative,
    Color? negativeSoft,
    Color? warning,
    Color? warningSoft,
    Color? surfaceAlt,
    Color? border,
    Color? inkSecondary,
    Color? inkMuted,
  }) {
    return LedgerThemeExtension(
      positive: positive ?? this.positive,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      negative: negative ?? this.negative,
      negativeSoft: negativeSoft ?? this.negativeSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
    );
  }

  @override
  LedgerThemeExtension lerp(covariant ThemeExtension<LedgerThemeExtension>? other, double t) {
    if (other is! LedgerThemeExtension) return this;
    return LedgerThemeExtension(
      positive: Color.lerp(positive, other.positive, t)!,
      positiveSoft: Color.lerp(positiveSoft, other.positiveSoft, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      negativeSoft: Color.lerp(negativeSoft, other.negativeSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
    );
  }
}

extension LedgerContextX on BuildContext {
  LedgerThemeExtension get ledger =>
      Theme.of(this).extension<LedgerThemeExtension>() ?? LedgerThemeExtension.light;
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
}

abstract final class AppTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primary,
      secondary: Color(0xFF1E293B),
      onSecondary: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightInk,
      error: AppColors.youOwe,
      onError: Colors.white,
      outline: AppColors.lightBorder,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: AppColors.lightCanvas,
      cardColor: AppColors.lightSurface,
      borderColor: AppColors.lightBorder,
      inkColor: AppColors.lightInk,
      inkMuted: AppColors.lightInkMuted,
      extension: LedgerThemeExtension.light,
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.primaryLight,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoftDark,
      onPrimaryContainer: AppColors.owedToYouDark,
      secondary: Color(0xFFCBD5E1),
      onSecondary: Color(0xFF0D1117),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      error: AppColors.youOweDark,
      onError: Color(0xFF0D1117),
      outline: AppColors.darkBorder,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: AppColors.darkCanvas,
      cardColor: AppColors.darkSurface,
      borderColor: AppColors.darkBorder,
      inkColor: AppColors.darkInk,
      inkMuted: AppColors.darkInkMuted,
      extension: LedgerThemeExtension.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color borderColor,
    required Color inkColor,
    required Color inkMuted,
    required LedgerThemeExtension extension,
  }) {
    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        color: inkColor,
        height: 1.15,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: inkColor,
        height: 1.25,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: inkColor,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: inkColor,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: inkColor,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: inkColor,
        height: 1.4,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: inkMuted,
        height: 1.4,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: inkMuted,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: inkColor,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: inkMuted,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: inkMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      extensions: [extension],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: inkColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        hintStyle: TextStyle(color: inkMuted, fontSize: 14),
        labelStyle: TextStyle(color: inkMuted, fontSize: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          foregroundColor: inkColor,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          side: BorderSide(color: borderColor),
        ),
        labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: inkColor),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
        ),
      ),
    );
  }
}
