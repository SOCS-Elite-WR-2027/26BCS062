import 'sound_event.dart';

/// Represents a single finalized caption segment or detected non-speech event.
class CaptionEntry {
  const CaptionEntry({
    required this.id,
    required this.text,
    required this.speakerId,
    required this.timestamp,
    this.isSoundEvent = false,
    this.soundEventType,
    this.soundConfidence,
    this.isEdited = false,
  });

  final String id;
  final String text;
  final int speakerId; // 1-based anonymous speaker number (0 for non-speech)
  final DateTime timestamp;
  final bool isSoundEvent;
  final SoundEventType? soundEventType;
  final double? soundConfidence;
  final bool isEdited;

  String get speakerLabel => isSoundEvent ? 'Sound' : 'Speaker $speakerId';

  CaptionEntry copyWith({
    String? id,
    String? text,
    int? speakerId,
    DateTime? timestamp,
    bool? isSoundEvent,
    SoundEventType? soundEventType,
    double? soundConfidence,
    bool? isEdited,
  }) {
    return CaptionEntry(
      id: id ?? this.id,
      text: text ?? this.text,
      speakerId: speakerId ?? this.speakerId,
      timestamp: timestamp ?? this.timestamp,
      isSoundEvent: isSoundEvent ?? this.isSoundEvent,
      soundEventType: soundEventType ?? this.soundEventType,
      soundConfidence: soundConfidence ?? this.soundConfidence,
      isEdited: isEdited ?? this.isEdited,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'speakerId': speakerId,
      'timestamp': timestamp.toIso8601String(),
      'isSoundEvent': isSoundEvent,
      'soundEventType': soundEventType?.name,
      'soundConfidence': soundConfidence,
      'isEdited': isEdited,
    };
  }

  factory CaptionEntry.fromJson(Map<String, dynamic> json) {
    final isSound = json['isSoundEvent'] as bool? ?? false;
    return CaptionEntry(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      text: json['text'] as String? ?? '',
      speakerId: (json['speakerId'] as num?)?.toInt() ?? (isSound ? 0 : 1),
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
      isSoundEvent: isSound,
      soundEventType: isSound ? SoundEventType.fromName(json['soundEventType'] as String?) : null,
      soundConfidence: (json['soundConfidence'] as num?)?.toDouble(),
      isEdited: json['isEdited'] as bool? ?? false,
    );
  }
}
