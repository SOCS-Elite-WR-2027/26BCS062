import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/sound_event.dart';

/// Visual alert chip for non-speech sounds detected on-device.
class SoundEventChip extends StatelessWidget {
  const SoundEventChip({
    super.key,
    required this.type,
    required this.highContrast,
    this.confidence,
    this.showUrgentPulse = false,
  });

  final SoundEventType type;
  final bool highContrast;
  final double? confidence;
  final bool showUrgentPulse;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = highContrast
        ? (isDark ? AppColors.hcAmberLight : AppColors.hcAmberDark)
        : (type.isUrgent
            ? (isDark ? AppColors.warningBright : AppColors.warning)
            : (isDark ? AppColors.cyanBright : AppColors.cyanDeep));
    final bg = highContrast
        ? (isDark ? AppColors.hcBlack : AppColors.white)
        : accent.withValues(alpha: isDark ? 0.18 : 0.12);
    final percent = confidence != null ? ' ${(confidence! * 100).round()}%' : '';

    return Semantics(
      label: 'Detected sound: ${type.label}$percent',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highContrast || showUrgentPulse ? accent : accent.withValues(alpha: 0.5),
            width: highContrast || showUrgentPulse ? 2.0 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(type.icon, size: 17, color: accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${type.label}$percent',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
