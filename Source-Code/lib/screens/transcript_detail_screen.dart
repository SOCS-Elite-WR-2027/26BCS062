import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/caption_entry.dart';
import '../models/transcript.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';
import '../widgets/caption_bubble.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/speaker_badge.dart';

/// Full transcript viewer and editor supporting renaming, in-transcript search,
/// editing text, reassigning anonymous speakers, adding notes, deleting lines
/// or the whole transcript, copying, and sharing.
class TranscriptDetailScreen extends StatefulWidget {
  const TranscriptDetailScreen({
    super.key,
    required this.transcriptId,
    required this.settingsController,
    required this.transcriptController,
  });

  final String transcriptId;
  final SettingsController settingsController;
  final TranscriptController transcriptController;

  @override
  State<TranscriptDetailScreen> createState() => _TranscriptDetailScreenState();
}

class _TranscriptDetailScreenState extends State<TranscriptDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.transcriptController,
        widget.settingsController,
      ]),
      builder: (context, _) {
        final transcript = widget.transcriptController.byId(widget.transcriptId);
        if (transcript == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Transcript')),
            body: const EmptyStateView(
              icon: Icons.description_outlined,
              title: 'Transcript removed',
              message: 'This transcript is no longer available on this device.',
            ),
          );
        }

        final settings = widget.settingsController.settings;
        final scheme = Theme.of(context).colorScheme;
        final filtered = _query.trim().isEmpty
            ? transcript.entries
            : transcript.entries.where((e) {
                final q = _query.trim().toLowerCase();
                return e.text.toLowerCase().contains(q) ||
                    e.speakerLabel.toLowerCase().contains(q);
              }).toList();

        return Scaffold(
          appBar: AppBar(
            title: _searching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search inside transcript...',
                      border: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  )
                : Text(
                    transcript.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            actions: [
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search in transcript',
                icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() {
                    if (_searching) {
                      _searching = false;
                      _query = '';
                      _searchController.clear();
                    } else {
                      _searching = true;
                    }
                  });
                },
              ),
              PopupMenuButton<String>(
                tooltip: 'Transcript options',
                onSelected: (value) async {
                  switch (value) {
                    case 'rename':
                      await _renameDialog(context, transcript);
                      break;
                    case 'copy':
                      await _copyTranscript(context, transcript, settings.showTimestamps);
                      break;
                    case 'share':
                      await widget.transcriptController.shareTranscript(
                        transcript,
                        includeTimestamps: settings.showTimestamps,
                      );
                      break;
                    case 'delete':
                      await _deleteTranscriptDialog(context, transcript);
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'rename',
                    child: ListTile(
                      leading: Icon(Icons.drive_file_rename_outline_rounded),
                      title: Text('Rename transcript'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      leading: Icon(Icons.copy_rounded),
                      title: Text('Copy all text'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: ListTile(
                      leading: Icon(Icons.share_outlined),
                      title: Text('Share / Export'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline_rounded),
                      title: Text('Delete transcript'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Summary metadata strip
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    border: Border(
                      bottom: BorderSide(
                        color: settings.highContrast
                            ? scheme.outline
                            : scheme.outlineVariant,
                        width: settings.highContrast ? 1.5 : 1.0,
                      ),
                    ),
                  ),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _DetailMeta(
                        icon: Icons.calendar_today_rounded,
                        text: Formatters.dateLabel(transcript.createdAt),
                      ),
                      _DetailMeta(
                        icon: Icons.schedule_rounded,
                        text: Formatters.duration(transcript.duration),
                      ),
                      _DetailMeta(
                        icon: Icons.groups_outlined,
                        text: Formatters.pluralize(transcript.speakerCount, 'speaker'),
                      ),
                      if (transcript.soundEventCount > 0)
                        _DetailMeta(
                          icon: Icons.notifications_active_outlined,
                          text: Formatters.pluralize(transcript.soundEventCount, 'sound alert'),
                        ),
                    ],
                  ),
                ),

                // Caption lines
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyStateView(
                          icon: _query.isNotEmpty
                              ? Icons.search_off_rounded
                              : Icons.notes_rounded,
                          title: _query.isNotEmpty
                              ? 'No matching lines'
                              : 'No entries yet',
                          message: _query.isNotEmpty
                              ? 'No captions matched "$_query".'
                              : 'Tap the + button below to add a manual note.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final entry = filtered[index];
                            final matched = _query.trim().isNotEmpty;
                            return CaptionBubble(
                              entry: entry,
                              captionFontSize: settings.captionFontSize,
                              showTimestamp: settings.showTimestamps,
                              highContrast: settings.highContrast,
                              isHighlighted: matched,
                              onTap: () => _editEntryDialog(context, transcript, entry),
                              onLongPress: () => _deleteEntryDialog(context, transcript, entry),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addEntryDialog(context, transcript),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Line'),
          ),
        );
      },
    );
  }

  Future<void> _renameDialog(BuildContext context, Transcript transcript) async {
    final controller = TextEditingController(text: transcript.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Transcript'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newTitle != null && newTitle.trim().isNotEmpty) {
      await widget.transcriptController.renameTranscript(transcript.id, newTitle);
    }
  }

  Future<void> _editEntryDialog(
    BuildContext context,
    Transcript transcript,
    CaptionEntry entry,
  ) async {
    final controller = TextEditingController(text: entry.text);
    var speakerId = entry.speakerId == 0 ? 1 : entry.speakerId;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(entry.isSoundEvent ? 'Edit Sound Event' : 'Edit Caption Line'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Text'),
                ),
                if (!entry.isSoundEvent) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Speaker Label',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var id = 1; id <= AppConstants.maxQuickSpeakers; id++)
                        SpeakerBadge(
                          speakerId: id,
                          compact: true,
                          highContrast: widget.settingsController.settings.highContrast,
                          selected: speakerId == id,
                          onTap: () => setDialogState(() => speakerId = id),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop('delete'),
              child: const Text('Delete'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop('save'),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (result == 'delete') {
      await widget.transcriptController.deleteEntry(
        transcriptId: transcript.id,
        entryId: entry.id,
      );
    } else if (result == 'save' && controller.text.trim().isNotEmpty) {
      await widget.transcriptController.editEntry(
        transcriptId: transcript.id,
        entryId: entry.id,
        newText: controller.text,
        newSpeakerId: entry.isSoundEvent ? 0 : speakerId,
      );
    }
  }

  Future<void> _addEntryDialog(BuildContext context, Transcript transcript) async {
    final controller = TextEditingController();
    var speakerId = 1;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Caption Line'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Enter text to append to this transcript...',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Assign Speaker',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var id = 1; id <= AppConstants.maxQuickSpeakers; id++)
                      SpeakerBadge(
                        speakerId: id,
                        compact: true,
                        highContrast: widget.settingsController.settings.highContrast,
                        selected: speakerId == id,
                        onTap: () => setDialogState(() => speakerId = id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await widget.transcriptController.addManualEntry(
        transcriptId: transcript.id,
        text: controller.text,
        speakerId: speakerId,
      );
    }
  }

  Future<void> _deleteEntryDialog(
    BuildContext context,
    Transcript transcript,
    CaptionEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this line?'),
        content: Text(entry.text, maxLines: 3, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.transcriptController.deleteEntry(
        transcriptId: transcript.id,
        entryId: entry.id,
      );
    }
  }

  Future<void> _deleteTranscriptDialog(
    BuildContext context,
    Transcript transcript,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transcript?'),
        content: Text(
          '"${transcript.title}" will be permanently deleted from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await widget.transcriptController.deleteTranscript(transcript.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _copyTranscript(
    BuildContext context,
    Transcript transcript,
    bool includeTimestamps,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: transcript.toExportText(includeTimestamps: includeTimestamps)),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transcript copied to clipboard')),
    );
  }
}

class _DetailMeta extends StatelessWidget {
  const _DetailMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.primary),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
