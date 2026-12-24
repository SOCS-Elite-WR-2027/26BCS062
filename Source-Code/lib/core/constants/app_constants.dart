abstract final class AppConstants {
  static const String appName = 'SoundSight';
  static const String appTagline = 'Live Accessibility Captions & Sound Alerts';
  static const String appVersion = '1.0.0';

  // Local storage keys (SharedPreferences)
  static const String storageKeySettings = 'soundsight_settings_v1';
  static const String storageKeyTranscripts = 'soundsight_transcripts_v1';

  // Caption sizing bounds (logical pixels / sp)
  static const double minCaptionFontSize = 16;
  static const double maxCaptionFontSize = 42;
  static const double defaultCaptionFontSize = 22;

  // Speaker auto-switch gap bounds (seconds)
  static const double minSpeakerGapSeconds = 1.0;
  static const double maxSpeakerGapSeconds = 8.0;
  static const double defaultSpeakerGapSeconds = 2.4;

  // Max speakers directly surfaced in quick-switch row
  static const int maxQuickSpeakers = 4;

  // Maximum stored transcript entries per session to keep UI snappy
  static const int maxEntriesPerSession = 2000;
}
