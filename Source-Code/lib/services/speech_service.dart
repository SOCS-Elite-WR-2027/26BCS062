import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Represents a device-supported speech recognition locale.
class SpeechLocaleOption {
  const SpeechLocaleOption({required this.localeId, required this.name});

  final String localeId;
  final String name;
}

/// Thin, defensive wrapper around `speech_to_text` that exposes initialization,
/// continuous dictation, locale listing, sound levels, and readable errors.
class SpeechService {
  SpeechService() : _speech = SpeechToText();

  final SpeechToText _speech;

  bool _initialized = false;
  bool get isInitialized => _initialized;
  bool get isListening => _speech.isListening;

  void Function(String status)? _onStatus;
  void Function(SpeechRecognitionError error)? _onError;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionError error)? onError,
  }) async {
    _onStatus = onStatus;
    _onError = onError;

    if (_initialized) return true;

    try {
      final available = await _speech.initialize(
        onStatus: (status) => _onStatus?.call(status),
        onError: (error) => _onError?.call(error),
        finalTimeout: const Duration(milliseconds: 1200),
      );
      _initialized = available;
      return available;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }

  Future<List<SpeechLocaleOption>> getLocales() async {
    try {
      if (!_initialized) return const [];
      final locales = await _speech.locales();
      final mapped = locales
          .map((l) => SpeechLocaleOption(localeId: l.localeId, name: l.name))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return mapped;
    } catch (_) {
      return const [];
    }
  }

  Future<bool> startListening({
    required void Function(SpeechRecognitionResult result) onResult,
    required void Function(double level) onSoundLevelChange,
    String? localeId,
  }) async {
    try {
      if (!_initialized) return false;
      await _speech.listen(
        onResult: onResult,
        onSoundLevelChange: onSoundLevelChange,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          localeId: localeId,
          listenFor: const Duration(seconds: 55),
          pauseFor: const Duration(seconds: 4),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {}
  }
}
