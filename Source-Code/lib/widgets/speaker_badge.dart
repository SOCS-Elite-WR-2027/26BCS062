import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';

/// Colorblind-safe anonymous speaker badge displaying both a compact symbol
/// (S1, S2...) and optional label so speakers remain distinguishable in high
/// contrast and grayscale viewing.
class SpeakerBadge extends StatelessWidget {
  const SpeakerBadge({
    super.key,
    required this.speakerId,
    required this.highContrast,
    this.compact = false,
    this.selected = false,
    this.onTap,
  });

  final int speakerId;
  final bool highContrast;
  final bool compact;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppColors.speakerAccent(
      speakerId,
      isDark: isDark,
      highContrast: highContrast,
    );
    final bg = selected
        ? accent
        : AppColors.speakerBackground(
            speakerId,
            isDark: isDark,
            highContrast: highContrast,
          );
    final fg = selected
        ? (isDark || highContrast ? AppColors.hcBlack : AppColors.white)
        : accent;
    final selectedFg = selected
        ? (accent.computeLuminance() > 0.45 ? AppColors.hcBlack : AppColors.white)
        : fg;

    final badge = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected || highContrast ? accent : accent.withValues(alpha: 0.45),
          width: selected || highContrast ? 1.8 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconForSpeaker(speakerId),
            size: compact ? 13 : 15,
            color: selectedFg,
          ),
          const SizedBox(width: 4),
          Text(
            compact ? 'S$speakerId' : 'Speaker $speakerId',
            style: TextStyle(
              fontSize: compact ? 12 : 12.5,
              fontWeight: FontWeight.w700,
              color: selectedFg,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Speaker $speakerId',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: badge,
      ),
    );
  }

  IconData _iconForSpeaker(int id) {
    return switch ((id - 1).abs() % 4) {
      0 => Icons.person_rounded,
      1 => Icons.record_voice_over_rounded,
      2 => Icons.spatial_audio_off_rounded,
      _ => Icons.voice_chat_rounded,
    };
  }
}
