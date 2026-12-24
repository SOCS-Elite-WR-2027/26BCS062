import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:uuid/uuid.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/constants/app_constants.dart';
import '../models/caption_entry.dart';
import '../models/sound_event.dart';
import '../models/transcript.dart';
import '../services/permission_service.dart';
import '../services/sound_classifier_service.dart';
import '../services/speech_service.dart';
import 'settings_controller.dart';
import 'transcript_controller.dart';

enum SessionMode {
  idle,
  listeningSpeech,
  ambientSoundOnly,
}

/// Coordinates live speech-to-text captioning, anonymous speaker labeling,
/// non-speech sound detection, runtime permissions, error recovery, privacy
/// mode, and transcript saving.
class CaptionSessionController extends ChangeNotifier {
  CaptionSessionController({
    required this.settingsController,
    required this.transcriptController,
    PermissionService? permissionService,
    SpeechService? speechService,
    SoundClassifierService? soundClassifier,
  })  : _permissions = permissionService ?? const PermissionService(),
        _speech = speechService ?? SpeechService(),
        _soundClassifier = soundClassifier ?? SoundClassifierService() {
    _soundSub = _soundClassifier.events.listen(_handleSoundEvent);
    _levelSub = _soundClassifier.normalizedLevel.listen(_handleLevelUpdate);
  }

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final PermissionService _permissions;
  final SpeechService _speech;
  final SoundClassifierService _soundClassifier;
  static const Uuid _uuid = Uuid();

  StreamSubscription<SoundEvent>? _soundSub;
  StreamSubscription<double>? _levelSub;
  Timer? _restartTimer;
  Timer? _elapsedTimer;
  Timer? _bannerTimer;

  SessionMode _mode = SessionMode.idle;
  MicPermissionState _micPermission = MicPermissionState.unknown;
  bool _speechAvailable = true;
  bool _isRestarting = false;
  bool _wantContinuousListening = false;

  final List<CaptionEntry> _entries = <CaptionEntry>[];
  String _partialText = '';
  double _soundLevel = 0.0;
  int _activeSpeakerId = 1;
  DateTime? _lastFinalSpeechTime;
  DateTime? _sessionStartedAt;
  Duration _elapsed = Duration.zero;
  String? _statusMessage;
  String? _errorMessage;
  SoundEvent? _latestSoundEvent;
  List<SpeechLocaleOption> _availableLocales = const [];

  // Getters
  SessionMode get mode => _mode;
  bool get isListening => _mode == SessionMode.listeningSpeech;
  bool get isAmbientMonitoring => _mode == SessionMode.ambientSoundOnly;
  bool get isActive => _mode != SessionMode.idle;
  MicPermissionState get micPermission => _micPermission;
  bool get speechAvailable => _speechAvailable;
  List<CaptionEntry> get entries => List.unmodifiable(_entries);
  String get partialText => _partialText;
  double get soundLevel => _soundLevel;
  int get activeSpeakerId => _activeSpeakerId;
  Duration get elapsed => _elapsed;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  SoundEvent? get latestSoundEvent => _latestSoundEvent;
  List<SpeechLocaleOption> get availableLocales => _availableLocales;
  bool get hasUnsavedContent => _entries.isNotEmpty || _partialText.trim().isNotEmpty;

  Future<void> refreshPermissionStatus() async {
    _micPermission = await _permissions.checkMicrophone();
    notifyListeners();
  }

  Future<MicPermissionState> requestMicrophonePermission() async {
    _micPermission = await _permissions.requestMicrophone();
    if (_micPermission == MicPermissionState.granted) {
      _errorMessage = null;
      await _ensureSpeechInitialized();
    } else if (_micPermission == MicPermissionState.permanentlyDenied) {
      _errorMessage =
          'Microphone permission is permanently denied. Enable it in Android App Settings to use live captions.';
    } else {
      _errorMessage =
          'Microphone permission is required for live speech captions and sound alerts.';
    }
    notifyListeners();
    return _micPermission;
  }

  Future<bool> openSystemSettings() => _permissions.openSystemSettings();

  Future<void> loadLocalesIfPossible() async {
    if (_micPermission == MicPermissionState.granted) {
      await _ensureSpeechInitialized();
    }
  }

  Future<bool> _ensureSpeechInitialized() async {
    final ok = await _speech.initialize(
      onStatus: _handleSpeechStatus,
      onError: _handleSpeechError,
    );
    _speechAvailable = ok;
    if (ok && _availableLocales.isEmpty) {
      _availableLocales = await _speech.getLocales();
    }
    return ok;
  }

  /// Starts live speech-to-text captions. Falls back gracefully with clear
  /// messaging when permissions are denied or no recognizer service exists.
  Future<bool> startLiveCaptions() async {
    _errorMessage = null;
    _statusMessage = 'Checking microphone permission...';
    notifyListeners();

    await _soundClassifier.stopAmbientMonitoring();

    var perm = await _permissions.checkMicrophone();
    if (perm != MicPermissionState.granted) {
      perm = await _permissions.requestMicrophone();
    }
    _micPermission = perm;

    if (perm != MicPermissionState.granted) {
      _mode = SessionMode.idle;
      _statusMessage = null;
      _errorMessage = perm == MicPermissionState.permanentlyDenied
          ? 'Microphone access is blocked. Open Settings to allow microphone permission for SoundSight.'
          : 'Microphone access was denied. SoundSight needs the microphone to convert speech to captions.';
      notifyListeners();
      return false;
    }

    final ready = await _ensureSpeechInitialized();
    if (!ready) {
      _mode = SessionMode.idle;
      _statusMessage = null;
      _errorMessage =
          'Speech recognition service is unavailable on this device. You can still use Ambient Sound Monitor or add manual caption notes below.';
      notifyListeners();
      return false;
    }

    _sessionStartedAt ??= DateTime.now();
    _wantContinuousListening = true;
    _mode = SessionMode.listeningSpeech;
    _statusMessage = 'Listening live...';
    _startElapsedTimer();
    _applyWakelock(true);
    notifyListeners();

    final started = await _beginSpeechCycle();
    if (!started) {
      _wantContinuousListening = false;
      _mode = SessionMode.idle;
      _statusMessage = null;
      _errorMessage =
          'Could not start the speech recognizer. Check that Google Speech Services or a device recognizer is enabled.';
      _applyWakelock(false);
      _stopElapsedTimer();
      notifyListeners();
      return false;
    }
    return true;
  }

  /// Starts standalone PCM ambient sound monitoring (when speech captions are
  /// stopped/unavailable) for real-time non-speech alerts.
  Future<bool> startAmbientMonitor() async {
    _errorMessage = null;
    await stopSession();

    var perm = await _permissions.checkMicrophone();
    if (perm != MicPermissionState.granted) {
      perm = await _permissions.requestMicrophone();
    }
    _micPermission = perm;

    if (perm != MicPermissionState.granted) {
      _errorMessage = perm == MicPermissionState.permanentlyDenied
          ? 'Microphone access is blocked. Open Settings to enable SoundSight ambient alerts.'
          : 'Microphone permission is needed to detect surrounding sounds.';
      notifyListeners();
      return false;
    }

    final started = await _soundClassifier.startAmbientMonitoring();
    if (!started) {
      _errorMessage =
          'Could not access raw microphone audio stream on this device for ambient sound recognition.';
      notifyListeners();
      return false;
    }

    _sessionStartedAt ??= DateTime.now();
    _mode = SessionMode.ambientSoundOnly;
    _statusMessage = 'Monitoring ambient non-speech sounds...';
    _startElapsedTimer();
    _applyWakelock(true);
    notifyListeners();
    return true;
  }

  Future<bool> _beginSpeechCycle() async {
    return _speech.startListening(
      onResult: _handleSpeechResult,
      onSoundLevelChange: (level) {
        _soundClassifier.ingestSpeechSoundLevel(
          level,
          detectEvents: settingsController.settings.soundRecognitionEnabled,
        );
      },
      localeId: settingsController.settings.localeId,
    );
  }

  Future<void> stopSession() async {
    _wantContinuousListening = false;
    _restartTimer?.cancel();
    _restartTimer = null;
    _stopElapsedTimer();

    // Commit any active partial line so the user doesn't lose words on stop.
    final pending = _partialText.trim();
    if (pending.isNotEmpty) {
      _appendSpeechEntry(pending);
      _partialText = '';
    }

    await _speech.stop();
    await _soundClassifier.stopAmbientMonitoring();

    _mode = SessionMode.idle;
    _soundLevel = 0.0;
    _statusMessage = null;
    _applyWakelock(false);
    notifyListeners();
  }

  void setActiveSpeaker(int speakerId) {
    final clamped = speakerId.clamp(1, 9);
    if (_activeSpeakerId == clamped) return;
    _activeSpeakerId = clamped;
    notifyListeners();
  }

  void addManualNote(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _sessionStartedAt ??= DateTime.now();
    _appendSpeechEntry(clean);
    notifyListeners();
  }

  /// Updates an existing entry text or speaker label during the live session.
  void editLiveEntry(String entryId, String newText, {int? speakerId}) {
    final clean = newText.trim();
    if (clean.isEmpty) return;
    final idx = _entries.indexWhere((e) => e.id == entryId);
    if (idx == -1) return;
    _entries[idx] = _entries[idx].copyWith(
      text: clean,
      speakerId: speakerId ?? _entries[idx].speakerId,
      isEdited: true,
    );
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void dismissSoundAlert() {
    _latestSoundEvent = null;
    notifyListeners();
  }

  /// Saves current captions into the local library unless Private Mode blocks it.
  Future<Transcript?> saveCurrentSession({String? title}) async {
    if (settingsController.settings.privateMode) {
      _errorMessage = 'Private Mode is enabled. Turn off Private Mode in Settings to save transcripts.';
      notifyListeners();
      return null;
    }

    final pending = _partialText.trim();
    if (pending.isNotEmpty) {
      _appendSpeechEntry(pending);
      _partialText = '';
    }

    if (_entries.isEmpty) return null;

    final saved = await transcriptController.saveNewTranscript(
      entries: _entries,
      startedAt: _sessionStartedAt ?? DateTime.now(),
      duration: _elapsed,
      title: title,
      localeId: settingsController.settings.localeId,
    );
    return saved;
  }

  void resetSessionBuffer() {
    _entries.clear();
    _partialText = '';
    _sessionStartedAt = isActive ? DateTime.now() : null;
    _elapsed = Duration.zero;
    _lastFinalSpeechTime = null;
    _latestSoundEvent = null;
    _activeSpeakerId = 1;
    notifyListeners();
  }

  Future<Transcript?> finishAndMaybeSave({bool forceSave = false}) async {
    await stopSession();
    final settings = settingsController.settings;
    Transcript? saved;
    if ((forceSave || settings.autoSaveTranscripts) &&
        !settings.privateMode &&
        _entries.isNotEmpty) {
      saved = await saveCurrentSession();
    }
    if (saved != null) {
      resetSessionBuffer();
    }
    return saved;
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return;

    _soundClassifier.notifySpeechActivity();
    _errorMessage = null;

    if (result.finalResult) {
      final now = DateTime.now();
      _maybeAutoSwitchSpeaker(now);
      _appendSpeechEntry(words);
      _partialText = '';
      _lastFinalSpeechTime = now;
    } else {
      _partialText = words;
    }
    notifyListeners();
  }

  void _maybeAutoSwitchSpeaker(DateTime now) {
    final settings = settingsController.settings;
    if (!settings.autoSpeakerSwitch || _lastFinalSpeechTime == null) return;
    final gap = now.difference(_lastFinalSpeechTime!);
    if (gap.inMilliseconds >= (settings.speakerGapSeconds * 1000).round()) {
      _activeSpeakerId = (_activeSpeakerId % AppConstants.maxQuickSpeakers) + 1;
    }
  }

  void _appendSpeechEntry(String text) {
    if (_entries.length >= AppConstants.maxEntriesPerSession) {
      _entries.removeAt(0);
    }
    _entries.add(
      CaptionEntry(
        id: _uuid.v4(),
        text: text,
        speakerId: _activeSpeakerId,
        timestamp: DateTime.now(),
      ),
    );
  }

  void _handleSoundEvent(SoundEvent event) {
    if (!settingsController.settings.soundRecognitionEnabled) return;

    _latestSoundEvent = event;
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 5), () {
      _latestSoundEvent = null;
      notifyListeners();
    });

    if (_entries.length >= AppConstants.maxEntriesPerSession) {
      _entries.removeAt(0);
    }
    _entries.add(
      CaptionEntry(
        id: _uuid.v4(),
        text: event.type.label,
        speakerId: 0,
        timestamp: event.timestamp,
        isSoundEvent: true,
        soundEventType: event.type,
        soundConfidence: event.confidence,
      ),
    );

    if (settingsController.settings.vibrationAlerts) {
      if (event.type.isUrgent) {
        unawaited(HapticFeedback.heavyImpact());
      } else {
        unawaited(HapticFeedback.mediumImpact());
      }
    }
    notifyListeners();
  }

  void _handleLevelUpdate(double level) {
    if ((level - _soundLevel).abs() < 0.015) return;
    _soundLevel = level;
    notifyListeners();
  }

  void _handleSpeechStatus(String status) {
    if (!_wantContinuousListening || _mode != SessionMode.listeningSpeech) return;
    if (status == 'notListening' || status == 'done') {
      _scheduleSpeechRestart();
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    final msg = error.errorMsg.toLowerCase();
    // Normal Android silence / no-match timeouts simply restart seamlessly.
    final isTimeout = msg.contains('no_match') ||
        msg.contains('speech_timeout') ||
        msg.contains('timeout') ||
        msg.contains('client');

    if (isTimeout && _wantContinuousListening && _mode == SessionMode.listeningSpeech) {
      _scheduleSpeechRestart(delayMs: 350);
      return;
    }

    if (msg.contains('permission')) {
      _wantContinuousListening = false;
      _mode = SessionMode.idle;
      _micPermission = MicPermissionState.denied;
      _errorMessage = 'Microphone permission was revoked. Please allow access to continue.';
      _applyWakelock(false);
      _stopElapsedTimer();
      notifyListeners();
      return;
    }

    if (msg.contains('network')) {
      _errorMessage =
          'Speech recognizer needs network access for this language. Try downloading an offline language pack in Android settings.';
    } else if (msg.contains('recognizer') || msg.contains('not_available')) {
      _wantContinuousListening = false;
      _mode = SessionMode.idle;
      _errorMessage = 'Device speech recognition service is unavailable.';
      _applyWakelock(false);
      _stopElapsedTimer();
    } else if (_wantContinuousListening) {
      _statusMessage = 'Reconnecting speech listener...';
      _scheduleSpeechRestart(delayMs: 700);
    }
    notifyListeners();
  }

  void _scheduleSpeechRestart({int delayMs = 280}) {
    if (_isRestarting || !_wantContinuousListening || _mode != SessionMode.listeningSpeech) {
      return;
    }
    _isRestarting = true;
    _restartTimer?.cancel();
    _restartTimer = Timer(Duration(milliseconds: delayMs), () async {
      _isRestarting = false;
      if (!_wantContinuousListening || _mode != SessionMode.listeningSpeech) return;
      final ok = await _beginSpeechCycle();
      if (ok) {
        _statusMessage = 'Listening live...';
        notifyListeners();
      }
    });
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_sessionStartedAt != null) {
        _elapsed = DateTime.now().difference(_sessionStartedAt!);
        notifyListeners();
      }
    });
  }

  void _stopElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  void _applyWakelock(bool enable) {
    try {
      if (enable && settingsController.settings.keepScreenOn) {
        unawaited(WakelockPlus.enable());
      } else {
        unawaited(WakelockPlus.disable());
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _wantContinuousListening = false;
    _restartTimer?.cancel();
    _elapsedTimer?.cancel();
    _bannerTimer?.cancel();
    _soundSub?.cancel();
    _levelSub?.cancel();
    unawaited(_speech.cancel());
    unawaited(_soundClassifier.dispose());
    _applyWakelock(false);
    super.dispose();
  }
}
