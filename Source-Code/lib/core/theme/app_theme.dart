import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Builds Material 3 ThemeData for Light, Dark, High-Contrast Light, and
/// High-Contrast Dark modes using the Cyan, Navy, and White brand system.
abstract final class AppTheme {
  static ThemeData buildLight({required bool highContrast}) {
    final colorScheme = highContrast
        ? const ColorScheme.highContrastLight(
            primary: AppColors.hcCyanDark,
            onPrimary: AppColors.white,
            primaryContainer: AppColors.white,
            onPrimaryContainer: AppColors.hcBlack,
            secondary: AppColors.hcNavy,
            onSecondary: AppColors.white,
            secondaryContainer: AppColors.offWhite,
            onSecondaryContainer: AppColors.hcBlack,
            surface: AppColors.white,
            onSurface: AppColors.hcBlack,
            onSurfaceVariant: AppColors.hcNavy,
            outline: AppColors.hcBlack,
            outlineVariant: AppColors.hcNavy,
            error: Color(0xFF990000),
            onError: AppColors.white,
            surfaceContainerLowest: AppColors.white,
            surfaceContainerLow: AppColors.white,
            surfaceContainer: AppColors.offWhite,
            surfaceContainerHigh: AppColors.mist,
            surfaceContainerHighest: AppColors.slateBorder,
          )
        : const ColorScheme.light(
            primary: AppColors.cyanDeep,
            onPrimary: AppColors.white,
            primaryContainer: AppColors.cyanTint,
            onPrimaryContainer: AppColors.navyDark,
            secondary: AppColors.navy,
            onSecondary: AppColors.white,
            secondaryContainer: AppColors.mist,
            onSecondaryContainer: AppColors.navy,
            tertiary: AppColors.cyan,
            onTertiary: AppColors.white,
            surface: AppColors.offWhite,
            onSurface: AppColors.navyDark,
            onSurfaceVariant: AppColors.slateText,
            outline: AppColors.slateBorder,
            outlineVariant: AppColors.mist,
            error: AppColors.danger,
            onError: AppColors.white,
            surfaceContainerLowest: AppColors.white,
            surfaceContainerLow: AppColors.white,
            surfaceContainer: Color(0xFFEDF3F8),
            surfaceContainerHigh: AppColors.mist,
            surfaceContainerHighest: Color(0xFFD9E5EF),
          );

    return _buildBaseTheme(
      colorScheme: colorScheme,
      brightness: Brightness.light,
      highContrast: highContrast,
    );
  }

  static ThemeData buildDark({required bool highContrast}) {
    final colorScheme = highContrast
        ? const ColorScheme.highContrastDark(
            primary: AppColors.hcCyanLight,
            onPrimary: AppColors.hcBlack,
            primaryContainer: AppColors.hcBlack,
            onPrimaryContainer: AppColors.hcCyanLight,
            secondary: AppColors.hcAmberLight,
            onSecondary: AppColors.hcBlack,
            secondaryContainer: AppColors.hcBlack,
            onSecondaryContainer: AppColors.white,
            surface: AppColors.hcBlack,
            onSurface: AppColors.white,
            onSurfaceVariant: Color(0xFFE5F2FF),
            outline: AppColors.white,
            outlineVariant: AppColors.hcCyanLight,
            error: Color(0xFFFF6B6B),
            onError: AppColors.hcBlack,
            surfaceContainerLowest: AppColors.hcBlack,
            surfaceContainerLow: AppColors.hcBlack,
            surfaceContainer: Color(0xFF0A0F18),
            surfaceContainerHigh: Color(0xFF101826),
            surfaceContainerHighest: Color(0xFF192438),
          )
        : const ColorScheme.dark(
            primary: AppColors.cyanBright,
            onPrimary: AppColors.navyDark,
            primaryContainer: AppColors.navySurface,
            onPrimaryContainer: AppColors.cyanTint,
            secondary: Color(0xFF8FB5DB),
            onSecondary: AppColors.navyDark,
            secondaryContainer: AppColors.navyMid,
            onSecondaryContainer: AppColors.white,
            tertiary: AppColors.cyan,
            onTertiary: AppColors.navyDark,
            surface: AppColors.navyDark,
            onSurface: AppColors.white,
            onSurfaceVariant: Color(0xFFB3C7DC),
            outline: Color(0xFF2D4C73),
            outlineVariant: Color(0xFF1C3554),
            error: Color(0xFFFF6B6B),
            onError: AppColors.navyDark,
            surfaceContainerLowest: Color(0xFF050F1E),
            surfaceContainerLow: AppColors.navy,
            surfaceContainer: AppColors.navyMid,
            surfaceContainerHigh: AppColors.navySurface,
            surfaceContainerHighest: Color(0xFF224878),
          );

    return _buildBaseTheme(
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      highContrast: highContrast,
    );
  }

  static ThemeData _buildBaseTheme({
    required ColorScheme colorScheme,
    required Brightness brightness,
    required bool highContrast,
  }) {
    final isDark = brightness == Brightness.dark;
    final borderWidth = highContrast ? 2.0 : 1.0;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: highContrast ? 0 : 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: highContrast ? colorScheme.outline : colorScheme.outlineVariant,
            width: borderWidth,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 74,
        backgroundColor: isDark ? colorScheme.surfaceContainerLow : AppColors.white,
        indicatorColor: highContrast
            ? colorScheme.primary
            : colorScheme.primary.withValues(alpha: isDark ? 0.24 : 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
              color: highContrast ? colorScheme.onPrimary : colorScheme.primary,
              size: 25,
            );
          }
          return IconThemeData(
            color: colorScheme.onSurfaceVariant,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
          );
        }),
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: highContrast
                ? BorderSide(color: colorScheme.onSurface, width: 1.5)
                : BorderSide.none,
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          side: BorderSide(color: colorScheme.outline, width: borderWidth),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outline, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: highContrast ? colorScheme.outline : colorScheme.outlineVariant,
            width: borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: highContrast ? 2.5 : 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(
          color: highContrast ? colorScheme.outline : colorScheme.outlineVariant,
          width: borderWidth,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isDark ? AppColors.white : AppColors.navyDark,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.navyDark : AppColors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: highContrast ? colorScheme.outline : colorScheme.outlineVariant,
        thickness: highContrast ? 1.5 : 1,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineWidth: WidgetStatePropertyAll(highContrast ? 2.0 : 1.5),
      ),
    );
  }
}
