import 'package:material_ui/material_ui.dart';

/// Categories of non-speech sounds detected on-device via acoustic analysis.
enum SoundEventType {
  alarmAlert(
    label: 'Alarm / Alert Tone',
    shortLabel: 'Alarm',
    icon: Icons.warning_amber_rounded,
    isUrgent: true,
  ),
  bellRing(
    label: 'Bell / Ringtone',
    shortLabel: 'Ring/Bell',
    icon: Icons.notifications_active_rounded,
    isUrgent: true,
  ),
  doorKnock(
    label: 'Knock / Tap',
    shortLabel: 'Knock',
    icon: Icons.door_front_door_rounded,
    isUrgent: true,
  ),
  clapImpact(
    label: 'Clap / Sharp Impact',
    shortLabel: 'Clap/Impact',
    icon: Icons.pan_tool_alt_rounded,
    isUrgent: false,
  ),
  loudSound(
    label: 'Loud Sound',
    shortLabel: 'Loud',
    icon: Icons.volume_up_rounded,
    isUrgent: true,
  ),
  musicHum(
    label: 'Music / Steady Tone',
    shortLabel: 'Music/Tone',
    icon: Icons.music_note_rounded,
    isUrgent: false,
  ),
  backgroundNoise(
    label: 'Elevated Noise',
    shortLabel: 'Noise',
    icon: Icons.graphic_eq_rounded,
    isUrgent: false,
  );

  const SoundEventType({
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.isUrgent,
  });

  final String label;
  final String shortLabel;
  final IconData icon;
  final bool isUrgent;

  static SoundEventType fromName(String? name) {
    return SoundEventType.values.firstWhere(
      (e) => e.name == name,
      orElse: () => SoundEventType.loudSound,
    );
  }
}

/// Real-time detected acoustic event emitted by [SoundClassifierService].
class SoundEvent {
  const SoundEvent({
    required this.type,
    required this.confidence,
    required this.timestamp,
    required this.peakDb,
    required this.source,
  });

  final SoundEventType type;
  final double confidence; // 0.0 - 1.0
  final DateTime timestamp;
  final double peakDb; // Normalized approximate dB display estimate
  final String source; // e.g., 'mic-envelope' or 'pcm-analysis'
}
