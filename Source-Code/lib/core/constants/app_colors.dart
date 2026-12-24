import 'package:material_ui/material_ui.dart';

/// SoundSight color tokens crafted around Navy, Cyan, and White with
/// dedicated high-contrast overrides for maximum accessibility.
abstract final class AppColors {
  // Brand anchors
  static const Color navyDark = Color(0xFF07162A);
  static const Color navy = Color(0xFF0B1F3A);
  static const Color navyMid = Color(0xFF132E52);
  static const Color navySurface = Color(0xFF1A3B66);

  static const Color cyanBright = Color(0xFF00C4E0);
  static const Color cyan = Color(0xFF009DB8);
  static const Color cyanDeep = Color(0xFF006D82);
  static const Color cyanTint = Color(0xFFE0F7FB);

  static const Color white = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF3F7FA);
  static const Color mist = Color(0xFFE6EEF4);
  static const Color slateBorder = Color(0xFFC5D5E4);
  static const Color slateText = Color(0xFF475D73);

  // Semantic accents
  static const Color success = Color(0xFF0F9D6B);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBright = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFDC2626);

  // High-contrast anchors
  static const Color hcBlack = Color(0xFF000000);
  static const Color hcNavy = Color(0xFF001A33);
  static const Color hcCyanDark = Color(0xFF004B5E);
  static const Color hcCyanLight = Color(0xFF4DF0FF);
  static const Color hcAmberLight = Color(0xFFFFE066);
  static const Color hcAmberDark = Color(0xFF8A4B00);

  /// Colorblind-friendly speaker palettes keyed by 1-based speaker ID.
  static Color speakerAccent(int speakerId, {required bool isDark, required bool highContrast}) {
    final index = (speakerId - 1).abs() % 4;
    if (highContrast) {
      return isDark
          ? const [Color(0xFF4DF0FF), Color(0xFFFFE066), Color(0xFF7BFFB0), Color(0xFFFF9EE2)][index]
          : const [Color(0xFF004B5E), Color(0xFF7A3E00), Color(0xFF005A34), Color(0xFF6B0054)][index];
    }
    return isDark
        ? const [Color(0xFF33D4EE), Color(0xFFFBBF24), Color(0xFF34D399), Color(0xFFA78BFA)][index]
        : const [Color(0xFF006D82), Color(0xFFB45309), Color(0xFF047857), Color(0xFF6D28D9)][index];
  }

  static Color speakerBackground(int speakerId, {required bool isDark, required bool highContrast}) {
    final accent = speakerAccent(speakerId, isDark: isDark, highContrast: highContrast);
    if (highContrast) {
      return isDark ? hcBlack : white;
    }
    return accent.withValues(alpha: isDark ? 0.16 : 0.10);
  }
}
