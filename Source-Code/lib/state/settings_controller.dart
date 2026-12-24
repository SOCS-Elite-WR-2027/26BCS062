import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/storage_service.dart';

/// Holds and persists user accessibility, display, speech, and privacy settings.
class SettingsController extends ChangeNotifier {
  SettingsController({StorageService? storageService})
      : _storage = storageService ?? StorageService();

  final StorageService _storage;

  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  AppSettings get settings => _settings;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _settings = await _storage.loadSettings();
    _loaded = true;
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _storage.saveSettings(next);
  }

  Future<void> setThemeMode(ThemeMode mode) => update(_settings.copyWith(themeMode: mode));

  Future<void> setHighContrast(bool enabled) => update(_settings.copyWith(highContrast: enabled));

  Future<void> setCaptionFontSize(double size) =>
      update(_settings.copyWith(captionFontSize: size));

  Future<void> setShowTimestamps(bool show) => update(_settings.copyWith(showTimestamps: show));

  Future<void> setSoundRecognitionEnabled(bool enabled) =>
      update(_settings.copyWith(soundRecognitionEnabled: enabled));

  Future<void> setVibrationAlerts(bool enabled) =>
      update(_settings.copyWith(vibrationAlerts: enabled));

  Future<void> setAutoSpeakerSwitch(bool enabled) =>
      update(_settings.copyWith(autoSpeakerSwitch: enabled));

  Future<void> setSpeakerGapSeconds(double seconds) =>
      update(_settings.copyWith(speakerGapSeconds: seconds));

  Future<void> setKeepScreenOn(bool enabled) => update(_settings.copyWith(keepScreenOn: enabled));

  Future<void> setAutoSaveTranscripts(bool enabled) =>
      update(_settings.copyWith(autoSaveTranscripts: enabled));

  Future<void> setPrivateMode(bool enabled) => update(_settings.copyWith(privateMode: enabled));

  Future<void> setLocaleId(String? localeId) => update(
        localeId == null
            ? _settings.copyWith(clearLocaleId: true)
            : _settings.copyWith(localeId: localeId),
      );

  Future<void> resetToDefaults() => update(const AppSettings());
}
