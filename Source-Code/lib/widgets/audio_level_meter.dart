import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Compact live audio level meter driven directly by normalized mic amplitude.
class AudioLevelMeter extends StatelessWidget {
  const AudioLevelMeter({
    super.key,
    required this.level,
    required this.active,
    this.barCount = 18,
    this.height = 34,
  });

  final double level; // 0.0 - 1.0
  final bool active;
  final int barCount;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = active ? level.clamp(0.04, 1.0) : 0.0;

    return Semantics(
      label: active
          ? 'Microphone input level ${(clamped * 100).round()} percent'
          : 'Microphone inactive',
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(barCount, (index) {
            final center = (barCount - 1) / 2.0;
            final distance = (index - center).abs() / center;
            final envelope = math.max(0.22, 1.0 - distance * 0.72);
            final wave = 0.78 + 0.22 * math.sin(index * 1.15 + clamped * 6.2);
            final barFactor = active ? (clamped * envelope * wave).clamp(0.14, 1.0) : 0.14;
            final barHeight = height * barFactor;
            final isPeak = active && barFactor > 0.72;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              width: 4.5,
              height: barHeight,
              decoration: BoxDecoration(
                color: !active
                    ? scheme.outlineVariant
                    : (isPeak ? scheme.tertiary : scheme.primary),
                borderRadius: BorderRadius.circular(99),
              ),
            );
          }),
        ),
      ),
    );
  }
}
