import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';

/// Persisted user accessibility, appearance, speech, and privacy preferences.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.highContrast = false,
    this.captionFontSize = AppConstants.defaultCaptionFontSize,
    this.showTimestamps = true,
    this.soundRecognitionEnabled = true,
    this.vibrationAlerts = true,
    this.autoSpeakerSwitch = true,
    this.speakerGapSeconds = AppConstants.defaultSpeakerGapSeconds,
    this.keepScreenOn = true,
    this.autoSaveTranscripts = true,
    this.privateMode = false,
    this.localeId,
  });

  final ThemeMode themeMode;
  final bool highContrast;
  final double captionFontSize;
  final bool showTimestamps;
  final bool soundRecognitionEnabled;
  final bool vibrationAlerts;
  final bool autoSpeakerSwitch;
  final double speakerGapSeconds;
  final bool keepScreenOn;
  final bool autoSaveTranscripts;
  final bool privateMode;
  final String? localeId;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? highContrast,
    double? captionFontSize,
    bool? showTimestamps,
    bool? soundRecognitionEnabled,
    bool? vibrationAlerts,
    bool? autoSpeakerSwitch,
    double? speakerGapSeconds,
    bool? keepScreenOn,
    bool? autoSaveTranscripts,
    bool? privateMode,
    String? localeId,
    bool clearLocaleId = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      highContrast: highContrast ?? this.highContrast,
      captionFontSize: (captionFontSize ?? this.captionFontSize)
          .clamp(AppConstants.minCaptionFontSize, AppConstants.maxCaptionFontSize),
      showTimestamps: showTimestamps ?? this.showTimestamps,
      soundRecognitionEnabled: soundRecognitionEnabled ?? this.soundRecognitionEnabled,
      vibrationAlerts: vibrationAlerts ?? this.vibrationAlerts,
      autoSpeakerSwitch: autoSpeakerSwitch ?? this.autoSpeakerSwitch,
      speakerGapSeconds: (speakerGapSeconds ?? this.speakerGapSeconds)
          .clamp(AppConstants.minSpeakerGapSeconds, AppConstants.maxSpeakerGapSeconds),
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      autoSaveTranscripts: autoSaveTranscripts ?? this.autoSaveTranscripts,
      privateMode: privateMode ?? this.privateMode,
      localeId: clearLocaleId ? null : (localeId ?? this.localeId),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'highContrast': highContrast,
      'captionFontSize': captionFontSize,
      'showTimestamps': showTimestamps,
      'soundRecognitionEnabled': soundRecognitionEnabled,
      'vibrationAlerts': vibrationAlerts,
      'autoSpeakerSwitch': autoSpeakerSwitch,
      'speakerGapSeconds': speakerGapSeconds,
      'keepScreenOn': keepScreenOn,
      'autoSaveTranscripts': autoSaveTranscripts,
      'privateMode': privateMode,
      'localeId': localeId,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final themeName = json['themeMode'] as String?;
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(
      themeMode: themeMode,
      highContrast: json['highContrast'] as bool? ?? false,
      captionFontSize: ((json['captionFontSize'] as num?)?.toDouble() ??
              AppConstants.defaultCaptionFontSize)
          .clamp(AppConstants.minCaptionFontSize, AppConstants.maxCaptionFontSize),
      showTimestamps: json['showTimestamps'] as bool? ?? true,
      soundRecognitionEnabled: json['soundRecognitionEnabled'] as bool? ?? true,
      vibrationAlerts: json['vibrationAlerts'] as bool? ?? true,
      autoSpeakerSwitch: json['autoSpeakerSwitch'] as bool? ?? true,
      speakerGapSeconds: ((json['speakerGapSeconds'] as num?)?.toDouble() ??
              AppConstants.defaultSpeakerGapSeconds)
          .clamp(AppConstants.minSpeakerGapSeconds, AppConstants.maxSpeakerGapSeconds),
      keepScreenOn: json['keepScreenOn'] as bool? ?? true,
      autoSaveTranscripts: json['autoSaveTranscripts'] as bool? ?? true,
      privateMode: json['privateMode'] as bool? ?? false,
      localeId: json['localeId'] as String?,
    );
  }
}
