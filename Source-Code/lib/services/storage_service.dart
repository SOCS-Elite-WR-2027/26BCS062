import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/transcript.dart';

/// On-device persistence for SoundSight settings and saved transcripts.
/// All data remains locally on the user's device; nothing is uploaded.
class StorageService {
  StorageService({SharedPreferences? prefs}) : _prefsOverride = prefs;

  final SharedPreferences? _prefsOverride;
  SharedPreferences? _cachedPrefs;

  Future<SharedPreferences> _getPrefs() async {
    if (_prefsOverride != null) return _prefsOverride;
    return _cachedPrefs ??= await SharedPreferences.getInstance();
  }

  Future<AppSettings> loadSettings() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(AppConstants.storageKeySettings);
      if (raw == null || raw.isEmpty) return const AppSettings();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppSettings.fromJson(Map<String, dynamic>.from(decoded));
      }
      return const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<bool> saveSettings(AppSettings settings) async {
    try {
      final prefs = await _getPrefs();
      final encoded = jsonEncode(settings.toJson());
      return await prefs.setString(AppConstants.storageKeySettings, encoded);
    } catch (_) {
      return false;
    }
  }

  Future<List<Transcript>> loadTranscripts() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(AppConstants.storageKeyTranscripts);
      if (raw == null || raw.isEmpty) return <Transcript>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Transcript>[];

      final results = <Transcript>[];
      for (final item in decoded) {
        try {
          if (item is Map<String, dynamic>) {
            results.add(Transcript.fromJson(item));
          } else if (item is Map) {
            results.add(Transcript.fromJson(Map<String, dynamic>.from(item)));
          }
        } catch (_) {
          // Skip corrupt individual records instead of losing the whole library.
        }
      }
      results.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return results;
    } catch (_) {
      return <Transcript>[];
    }
  }

  Future<bool> saveTranscripts(List<Transcript> transcripts) async {
    try {
      final prefs = await _getPrefs();
      final encoded = jsonEncode(transcripts.map((t) => t.toJson()).toList());
      return await prefs.setString(AppConstants.storageKeyTranscripts, encoded);
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearTranscripts() async {
    try {
      final prefs = await _getPrefs();
      return await prefs.remove(AppConstants.storageKeyTranscripts);
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearAllData() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(AppConstants.storageKeyTranscripts);
      await prefs.remove(AppConstants.storageKeySettings);
      return true;
    } catch (_) {
      return false;
    }
  }
}
