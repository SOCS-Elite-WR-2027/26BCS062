import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/caption_entry.dart';
import '../models/sound_event.dart';
import 'sound_event_chip.dart';
import 'speaker_badge.dart';

/// Displays one finalized or editable caption segment (or sound alert event)
/// with generous padding, clear hierarchy, and adjustable caption font size.
class CaptionBubble extends StatelessWidget {
  const CaptionBubble({
    super.key,
    required this.entry,
    required this.captionFontSize,
    required this.showTimestamp,
    required this.highContrast,
    this.isHighlighted = false,
    this.onTap,
    this.onLongPress,
  });

  final CaptionEntry entry;
  final double captionFontSize;
  final bool showTimestamp;
  final bool highContrast;
  final bool isHighlighted;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (entry.isSoundEvent) {
      final eventType = entry.soundEventType ?? SoundEventType.loudSound;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SoundEventChip(
                      type: eventType,
                      confidence: entry.soundConfidence,
                      highContrast: highContrast,
                    ),
                    if (showTimestamp)
                      Text(
                        Formatters.clockTime(entry.timestamp),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final speakerAccent = AppColors.speakerAccent(
      entry.speakerId,
      isDark: isDark,
      highContrast: highContrast,
    );

    final borderColor = isHighlighted
        ? scheme.primary
        : (highContrast ? speakerAccent : scheme.outlineVariant);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: isHighlighted
            ? scheme.primaryContainer.withValues(alpha: highContrast ? 1.0 : 0.45)
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: borderColor,
            width: isHighlighted || highContrast ? 2.0 : 1.0,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SpeakerBadge(
                      speakerId: entry.speakerId,
                      highContrast: highContrast,
                    ),
                    const Spacer(),
                    if (entry.isEdited)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          'Edited',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (showTimestamp)
                      Text(
                        Formatters.clockTime(entry.timestamp),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  entry.text,
                  style: TextStyle(
                    fontSize: captionFontSize,
                    height: 1.38,
                    fontWeight: highContrast ? FontWeight.w600 : FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
