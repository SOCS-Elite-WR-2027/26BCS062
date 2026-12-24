import '../core/utils/formatters.dart';
import 'caption_entry.dart';

/// Represents a saved conversation transcript stored locally on-device.
class Transcript {
  const Transcript({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.entries,
    required this.durationMs,
    this.localeId,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<CaptionEntry> entries;
  final int durationMs;
  final String? localeId;

  Duration get duration => Duration(milliseconds: durationMs < 0 ? 0 : durationMs);

  int get speechSegmentCount => entries.where((e) => !e.isSoundEvent).length;

  int get soundEventCount => entries.where((e) => e.isSoundEvent).length;

  int get speakerCount {
    final speakers = entries
        .where((e) => !e.isSoundEvent && e.speakerId > 0)
        .map((e) => e.speakerId)
        .toSet();
    return speakers.length;
  }

  int get wordCount {
    var total = 0;
    for (final entry in entries) {
      if (entry.isSoundEvent) continue;
      final trimmed = entry.text.trim();
      if (trimmed.isNotEmpty) {
        total += trimmed.split(RegExp(r'\s+')).length;
      }
    }
    return total;
  }

  String get previewText {
    for (final entry in entries) {
      if (!entry.isSoundEvent && entry.text.trim().isNotEmpty) {
        return entry.text.trim();
      }
    }
    if (entries.isNotEmpty) return entries.first.text;
    return 'Empty transcript';
  }

  /// Checks whether title or any caption text matches [query] case-insensitively.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (title.toLowerCase().contains(q)) return true;
    for (final entry in entries) {
      if (entry.text.toLowerCase().contains(q)) return true;
      if (entry.speakerLabel.toLowerCase().contains(q)) return true;
      if (entry.soundEventType?.label.toLowerCase().contains(q) ?? false) return true;
    }
    return false;
  }

  /// Plain-text formatted transcript for sharing or clipboard export.
  String toExportText({bool includeTimestamps = true}) {
    final buffer = StringBuffer()
      ..writeln(title)
      ..writeln('Date: ${Formatters.dateLabel(createdAt)}')
      ..writeln('Duration: ${Formatters.duration(duration)}')
      ..writeln('Speakers: $speakerCount | Sound events: $soundEventCount')
      ..writeln('---');

    for (final entry in entries) {
      final timePart = includeTimestamps ? '[${Formatters.clockTime(entry.timestamp)}] ' : '';
      if (entry.isSoundEvent) {
        buffer.writeln('$timePart[Sound: ${entry.text}]');
      } else {
        buffer.writeln('$timePart${entry.speakerLabel}: ${entry.text}');
      }
    }
    return buffer.toString().trimRight();
  }

  Transcript copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<CaptionEntry>? entries,
    int? durationMs,
    String? localeId,
  }) {
    return Transcript(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      entries: entries ?? this.entries,
      durationMs: durationMs ?? this.durationMs,
      localeId: localeId ?? this.localeId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'entries': entries.map((e) => e.toJson()).toList(),
      'durationMs': durationMs,
      'localeId': localeId,
    };
  }

  factory Transcript.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'] as List<dynamic>? ?? const [];
    final entries = <CaptionEntry>[];
    for (final item in rawEntries) {
      if (item is Map<String, dynamic>) {
        entries.add(CaptionEntry.fromJson(item));
      } else if (item is Map) {
        entries.add(CaptionEntry.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    final created = DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    return Transcript(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? Formatters.defaultTranscriptTitle(created),
      createdAt: created,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? created,
      entries: entries,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      localeId: json['localeId'] as String?,
    );
  }
}
