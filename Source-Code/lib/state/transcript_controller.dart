import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/formatters.dart';
import '../models/caption_entry.dart';
import '../models/transcript.dart';
import '../services/storage_service.dart';

enum TranscriptFilter { all, withSounds, multiSpeaker }

enum TranscriptSort { newest, oldest, longest, title }

/// Manages the saved transcript library: persistence, search, filtering,
/// editing, renaming, speaker reassignment, deletion, and export/sharing.
class TranscriptController extends ChangeNotifier {
  TranscriptController({StorageService? storageService})
      : _storage = storageService ?? StorageService();

  final StorageService _storage;
  static const Uuid _uuid = Uuid();

  List<Transcript> _transcripts = <Transcript>[];
  String _searchQuery = '';
  TranscriptFilter _filter = TranscriptFilter.all;
  TranscriptSort _sort = TranscriptSort.newest;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  String get searchQuery => _searchQuery;
  TranscriptFilter get filter => _filter;
  TranscriptSort get sort => _sort;
  List<Transcript> get allTranscripts => List.unmodifiable(_transcripts);
  int get totalCount => _transcripts.length;

  int get totalSoundEvents =>
      _transcripts.fold(0, (sum, item) => sum + item.soundEventCount);

  List<Transcript> get filteredTranscripts {
    Iterable<Transcript> items = _transcripts;

    if (_searchQuery.trim().isNotEmpty) {
      items = items.where((t) => t.matchesQuery(_searchQuery));
    }

    switch (_filter) {
      case TranscriptFilter.withSounds:
        items = items.where((t) => t.soundEventCount > 0);
        break;
      case TranscriptFilter.multiSpeaker:
        items = items.where((t) => t.speakerCount >= 2);
        break;
      case TranscriptFilter.all:
        break;
    }

    final list = items.toList();
    switch (_sort) {
      case TranscriptSort.newest:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case TranscriptSort.oldest:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case TranscriptSort.longest:
        list.sort((a, b) => b.wordCount.compareTo(a.wordCount));
        break;
      case TranscriptSort.title:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }
    return list;
  }

  Transcript? byId(String id) {
    for (final item in _transcripts) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    _transcripts = await _storage.loadTranscripts();
    _loaded = true;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(TranscriptFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSort(TranscriptSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }

  Future<Transcript> saveNewTranscript({
    required List<CaptionEntry> entries,
    required DateTime startedAt,
    required Duration duration,
    String? title,
    String? localeId,
  }) async {
    final now = DateTime.now();
    final trimmedTitle = title?.trim();
    final transcript = Transcript(
      id: _uuid.v4(),
      title: (trimmedTitle != null && trimmedTitle.isNotEmpty)
          ? trimmedTitle
          : Formatters.defaultTranscriptTitle(startedAt),
      createdAt: startedAt,
      updatedAt: now,
      entries: List<CaptionEntry>.from(entries),
      durationMs: duration.inMilliseconds,
      localeId: localeId,
    );
    _transcripts = [transcript, ..._transcripts];
    notifyListeners();
    await _storage.saveTranscripts(_transcripts);
    return transcript;
  }

  Future<void> renameTranscript(String id, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    await _updateTranscript(
      id,
      (t) => t.copyWith(title: clean, updatedAt: DateTime.now()),
    );
  }

  Future<void> editEntry({
    required String transcriptId,
    required String entryId,
    required String newText,
    int? newSpeakerId,
  }) async {
    final clean = newText.trim();
    if (clean.isEmpty) return;
    await _updateTranscript(transcriptId, (t) {
      final updatedEntries = t.entries.map((entry) {
        if (entry.id != entryId) return entry;
        return entry.copyWith(
          text: clean,
          speakerId: newSpeakerId ?? entry.speakerId,
          isEdited: true,
        );
      }).toList();
      return t.copyWith(entries: updatedEntries, updatedAt: DateTime.now());
    });
  }

  Future<void> addManualEntry({
    required String transcriptId,
    required String text,
    required int speakerId,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    await _updateTranscript(transcriptId, (t) {
      final newEntry = CaptionEntry(
        id: _uuid.v4(),
        text: clean,
        speakerId: speakerId,
        timestamp: DateTime.now(),
        isEdited: true,
      );
      return t.copyWith(
        entries: [...t.entries, newEntry],
        updatedAt: DateTime.now(),
      );
    });
  }

  Future<void> deleteEntry({
    required String transcriptId,
    required String entryId,
  }) async {
    await _updateTranscript(transcriptId, (t) {
      final remaining = t.entries.where((e) => e.id != entryId).toList();
      return t.copyWith(entries: remaining, updatedAt: DateTime.now());
    });
  }

  Future<void> deleteTranscript(String id) async {
    _transcripts = _transcripts.where((t) => t.id != id).toList();
    notifyListeners();
    await _storage.saveTranscripts(_transcripts);
  }

  Future<void> clearAllTranscripts() async {
    _transcripts = <Transcript>[];
    notifyListeners();
    await _storage.clearTranscripts();
  }

  Future<void> shareTranscript(Transcript transcript, {bool includeTimestamps = true}) async {
    final text = transcript.toExportText(includeTimestamps: includeTimestamps);
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: transcript.title,
      ),
    );
  }

  Future<void> _updateTranscript(
    String id,
    Transcript Function(Transcript current) transform,
  ) async {
    final index = _transcripts.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final updated = List<Transcript>.from(_transcripts);
    updated[index] = transform(updated[index]);
    _transcripts = updated;
    notifyListeners();
    await _storage.saveTranscripts(_transcripts);
  }
}
