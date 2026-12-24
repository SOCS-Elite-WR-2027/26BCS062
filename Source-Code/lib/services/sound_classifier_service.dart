import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:record/record.dart';

import '../models/sound_event.dart';

/// On-device non-speech sound analyzer with two mutually exclusive modes so
/// Android's microphone is never contested:
///
/// 1. **Companion Envelope Mode** (`ingestSpeechSoundLevel`): runs alongside
///    `speech_to_text` using real-time dB sound-level telemetry to detect sharp
///    impacts, repeated knocks, sustained loud alerts, and elevated noise when
///    no speech words are arriving.
/// 2. **Standalone Ambient PCM Mode** (`startAmbientMonitoring`): uses `record`
///    (16 kHz mono PCM16) when live speech recognition is paused or unsupported
///    on a device, computing RMS dB, zero-crossing rate, crest factor, and
///    Goertzel band energy (low / mid / high) to classify non-speech sounds.
class SoundClassifierService {
  SoundClassifierService();

  static const int _sampleRate = 16000;
  static const Duration _eventCooldown = Duration(seconds: 4);

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _pcmSub;
  bool _ambientActive = false;

  final _eventController = StreamController<SoundEvent>.broadcast();
  final _levelController = StreamController<double>.broadcast();

  Stream<SoundEvent> get events => _eventController.stream;
  Stream<double> get normalizedLevel => _levelController.stream;
  bool get isAmbientActive => _ambientActive;

  // Envelope tracking state (shared concepts, separate cooldowns)
  double _noiseFloorDb = -35.0;
  double _prevDb = -35.0;
  int _sustainedLoudFrames = 0;
  int _sustainedNoiseFrames = 0;
  final List<DateTime> _recentImpulseTimes = <DateTime>[];
  DateTime _lastSpeechActivity = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastEventTime = DateTime.fromMillisecondsSinceEpoch(0);
  SoundEventType? _lastEventType;

  // Goertzel reference frequencies for fast tonal/band estimation
  static const List<double> _lowFreqs = [180, 320, 480];
  static const List<double> _midFreqs = [750, 1100, 1500];
  static const List<double> _highFreqs = [2200, 2900, 3700];

  /// Marks recent speech text activity so normal spoken words are not falsely
  /// flagged as non-speech sound alerts.
  void notifySpeechActivity() {
    _lastSpeechActivity = DateTime.now();
    _sustainedLoudFrames = 0;
  }

  /// Processes a real-time sound level value reported by `speech_to_text`.
  /// Android typically emits values around -2..10 dB; we normalize defensively.
  void ingestSpeechSoundLevel(double rawLevel, {required bool detectEvents}) {
    // Map common Android speech_to_text range (-10..15) smoothly to 0..1.
    final normalized = ((rawLevel + 2.0) / 12.0).clamp(0.0, 1.0);
    if (!_levelController.isClosed) {
      _levelController.add(normalized);
    }

    if (!detectEvents || _ambientActive) return;

    // Convert to a comparable relative dB scale (-50..0).
    final relDb = -50.0 + normalized * 50.0;
    final now = DateTime.now();
    final speakingRecently = now.difference(_lastSpeechActivity) < const Duration(milliseconds: 1100);

    // Slowly adapt ambient noise floor when energy is calm.
    if (relDb < _noiseFloorDb + 8.0) {
      _noiseFloorDb = _noiseFloorDb * 0.96 + relDb * 0.04;
    } else {
      _noiseFloorDb = _noiseFloorDb * 0.996 + relDb * 0.004;
    }

    final aboveFloor = relDb - _noiseFloorDb;
    final delta = relDb - _prevDb;
    _prevDb = relDb;

    // Clean stale impulse history.
    _recentImpulseTimes.removeWhere((t) => now.difference(t) > const Duration(milliseconds: 2200));

    if (!speakingRecently) {
      // Sharp transient spike without speech words.
      if (delta > 13.0 && aboveFloor > 15.0) {
        _recentImpulseTimes.add(now);
        if (_recentImpulseTimes.length >= 2) {
          _emitEvent(
            SoundEvent(
              type: SoundEventType.doorKnock,
              confidence: (0.62 + (aboveFloor / 60.0)).clamp(0.55, 0.92),
              timestamp: now,
              peakDb: normalized * 90.0,
              source: 'mic-envelope',
            ),
          );
          _recentImpulseTimes.clear();
          return;
        }
        _emitEvent(
          SoundEvent(
            type: SoundEventType.clapImpact,
            confidence: (0.55 + (delta / 50.0)).clamp(0.50, 0.88),
            timestamp: now,
            peakDb: normalized * 90.0,
            source: 'mic-envelope',
          ),
        );
        return;
      }

      // Sustained high energy with no speech recognition output.
      if (aboveFloor > 18.0 && normalized > 0.72) {
        _sustainedLoudFrames++;
        if (_sustainedLoudFrames >= 8) {
          _sustainedLoudFrames = 0;
          _emitEvent(
            SoundEvent(
              type: SoundEventType.loudSound,
              confidence: (0.65 + (normalized - 0.72)).clamp(0.60, 0.92),
              timestamp: now,
              peakDb: normalized * 95.0,
              source: 'mic-envelope',
            ),
          );
          return;
        }
      } else {
        _sustainedLoudFrames = math.max(0, _sustainedLoudFrames - 1);
      }

      // Elevated steady background noise.
      if (aboveFloor > 10.0 && normalized > 0.42 && delta.abs() < 4.5) {
        _sustainedNoiseFrames++;
        if (_sustainedNoiseFrames >= 24) {
          _sustainedNoiseFrames = 0;
          _emitEvent(
            SoundEvent(
              type: SoundEventType.backgroundNoise,
              confidence: 0.62,
              timestamp: now,
              peakDb: normalized * 75.0,
              source: 'mic-envelope',
            ),
          );
        }
      } else {
        _sustainedNoiseFrames = math.max(0, _sustainedNoiseFrames - 1);
      }
    } else {
      _sustainedLoudFrames = 0;
      _sustainedNoiseFrames = 0;
    }
  }

  /// Starts standalone PCM audio analysis for ambient non-speech detection.
  /// Returns `false` if permission is missing or the device refuses the stream.
  Future<bool> startAmbientMonitoring() async {
    if (_ambientActive) return true;
    try {
      _recorder ??= AudioRecorder();
      final permitted = await _recorder!.hasPermission(request: false);
      if (!permitted) return false;

      final stream = await _recorder!.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
        ),
      );

      _ambientActive = true;
      _resetTrackers();
      _pcmSub = stream.listen(
        _processPcmChunk,
        onError: (_) {
          unawaited(stopAmbientMonitoring());
        },
        onDone: () {
          _ambientActive = false;
        },
        cancelOnError: false,
      );
      return true;
    } catch (_) {
      _ambientActive = false;
      return false;
    }
  }

  Future<void> stopAmbientMonitoring() async {
    _ambientActive = false;
    try {
      await _pcmSub?.cancel();
    } catch (_) {}
    _pcmSub = null;
    try {
      if (_recorder != null && await _recorder!.isRecording()) {
        await _recorder!.stop();
      }
    } catch (_) {}
    if (!_levelController.isClosed) {
      _levelController.add(0.0);
    }
  }

  void _processPcmChunk(Uint8List bytes) {
    final sampleCount = bytes.length ~/ 2;
    if (sampleCount < 128) return;

    final data = ByteData.sublistView(bytes);
    final samples = Float32List(math.min(sampleCount, 1024));
    var sumSquares = 0.0;
    var peak = 0.0;
    var zeroCrossings = 0;
    var prevSample = 0.0;

    for (var i = 0; i < samples.length; i++) {
      final raw = data.getInt16(i * 2, Endian.little);
      final normalized = raw / 32768.0;
      samples[i] = normalized;
      sumSquares += normalized * normalized;
      final absVal = normalized.abs();
      if (absVal > peak) peak = absVal;
      if ((normalized >= 0 && prevSample < 0) || (normalized < 0 && prevSample >= 0)) {
        zeroCrossings++;
      }
      prevSample = normalized;
    }

    final rms = math.sqrt(sumSquares / samples.length);
    final db = 20.0 * (math.log(rms + 1e-6) / math.ln10); // roughly -120..0 dBFS
    final normalizedLevel = ((db + 55.0) / 50.0).clamp(0.0, 1.0);
    if (!_levelController.isClosed) {
      _levelController.add(normalizedLevel);
    }

    final zcr = zeroCrossings / samples.length;
    final crestFactor = rms > 1e-5 ? peak / rms : 1.0;

    final lowEnergy = _avgGoertzelPower(samples, _lowFreqs);
    final midEnergy = _avgGoertzelPower(samples, _midFreqs);
    final highEnergy = _avgGoertzelPower(samples, _highFreqs);
    final totalBand = lowEnergy + midEnergy + highEnergy + 1e-9;

    final lowRatio = lowEnergy / totalBand;
    final highRatio = highEnergy / totalBand;

    final now = DateTime.now();
    if (db < _noiseFloorDb + 8.0) {
      _noiseFloorDb = _noiseFloorDb * 0.96 + db * 0.04;
    } else {
      _noiseFloorDb = _noiseFloorDb * 0.996 + db * 0.004;
    }

    final aboveFloor = db - _noiseFloorDb;
    _recentImpulseTimes.removeWhere((t) => now.difference(t) > const Duration(milliseconds: 2200));

    // Ignore very quiet room ambience.
    if (db < -42.0 || aboveFloor < 10.0) {
      _sustainedLoudFrames = math.max(0, _sustainedLoudFrames - 1);
      return;
    }

    // 1. Sharp impulse (clap or knock) based on crest factor and band energy.
    if (crestFactor > 4.2 && aboveFloor > 14.0) {
      _recentImpulseTimes.add(now);
      if (lowRatio > 0.45 && _recentImpulseTimes.length >= 2) {
        _emitEvent(
          SoundEvent(
            type: SoundEventType.doorKnock,
            confidence: (0.64 + (lowRatio * 0.25)).clamp(0.58, 0.93),
            timestamp: now,
            peakDb: 40 + normalizedLevel * 55,
            source: 'pcm-analysis',
          ),
        );
        _recentImpulseTimes.clear();
        return;
      }
      if (zcr > 0.14 || crestFactor > 5.4) {
        _emitEvent(
          SoundEvent(
            type: SoundEventType.clapImpact,
            confidence: (0.58 + (crestFactor / 18.0)).clamp(0.52, 0.90),
            timestamp: now,
            peakDb: 40 + normalizedLevel * 55,
            source: 'pcm-analysis',
          ),
        );
        return;
      }
    }

    // 2. High-frequency tonal alert (alarm/siren/beep) or mid-high bell/ring.
    if (highRatio > 0.56 && aboveFloor > 14.0 && zcr > 0.18) {
      _sustainedLoudFrames++;
      if (_sustainedLoudFrames >= 4) {
        _sustainedLoudFrames = 0;
        _emitEvent(
          SoundEvent(
            type: db > -20.0 ? SoundEventType.alarmAlert : SoundEventType.bellRing,
            confidence: (0.66 + highRatio * 0.24).clamp(0.60, 0.94),
            timestamp: now,
            peakDb: 45 + normalizedLevel * 55,
            source: 'pcm-analysis',
          ),
        );
        return;
      }
    } else if (aboveFloor > 18.0 && db > -18.0) {
      _sustainedLoudFrames++;
      if (_sustainedLoudFrames >= 6) {
        _sustainedLoudFrames = 0;
        _emitEvent(
          SoundEvent(
            type: SoundEventType.loudSound,
            confidence: 0.72,
            timestamp: now,
            peakDb: 50 + normalizedLevel * 48,
            source: 'pcm-analysis',
          ),
        );
        return;
      }
    } else if (midEnergy > lowEnergy && aboveFloor > 10.0 && crestFactor < 2.8) {
      _sustainedNoiseFrames++;
      if (_sustainedNoiseFrames >= 20) {
        _sustainedNoiseFrames = 0;
        _emitEvent(
          SoundEvent(
            type: highRatio > 0.25 ? SoundEventType.musicHum : SoundEventType.backgroundNoise,
            confidence: 0.60,
            timestamp: now,
            peakDb: 38 + normalizedLevel * 45,
            source: 'pcm-analysis',
          ),
        );
      }
    }
  }

  /// Goertzel single-bin DFT power estimation — lightweight for mobile CPUs.
  double _avgGoertzelPower(Float32List samples, List<double> targetFreqs) {
    final n = samples.length;
    var sumPower = 0.0;
    for (final freq in targetFreqs) {
      final k = (0.5 + ((n * freq) / _sampleRate)).floor();
      final omega = (2.0 * math.pi * k) / n;
      final coeff = 2.0 * math.cos(omega);
      var q1 = 0.0;
      var q2 = 0.0;
      for (var i = 0; i < n; i++) {
        final q0 = coeff * q1 - q2 + samples[i];
        q2 = q1;
        q1 = q0;
      }
      final power = q1 * q1 + q2 * q2 - q1 * q2 * coeff;
      sumPower += power / (n * n);
    }
    return sumPower / targetFreqs.length;
  }

  void _emitEvent(SoundEvent event) {
    final now = event.timestamp;
    final cooldown = event.type == _lastEventType
        ? _eventCooldown
        : const Duration(milliseconds: 2200);
    if (now.difference(_lastEventTime) < cooldown) return;
    _lastEventTime = now;
    _lastEventType = event.type;
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  void _resetTrackers() {
    _sustainedLoudFrames = 0;
    _sustainedNoiseFrames = 0;
    _recentImpulseTimes.clear();
  }

  Future<void> dispose() async {
    await stopAmbientMonitoring();
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = null;
    await _eventController.close();
    await _levelController.close();
  }
}
