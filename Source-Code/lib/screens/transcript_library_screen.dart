import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';
import '../models/transcript.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';
import '../widgets/empty_state_view.dart';
import 'transcript_detail_screen.dart';

/// Screen 3: Transcript Library for searching, filtering, sorting, renaming,
/// sharing, opening, and deleting saved transcripts.
class TranscriptLibraryScreen extends StatefulWidget {
  const TranscriptLibraryScreen({
    super.key,
    required this.settingsController,
    required this.transcriptController,
    required this.onStartCaptions,
  });

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final VoidCallback onStartCaptions;

  @override
  State<TranscriptLibraryScreen> createState() => _TranscriptLibraryScreenState();
}

class _TranscriptLibraryScreenState extends State<TranscriptLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.transcriptController.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.transcriptController;
    final highContrast = widget.settingsController.settings.highContrast;
    final items = controller.filteredTranscripts;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Transcript Library'),
            Text(
              Formatters.pluralize(controller.totalCount, 'saved conversation'),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<TranscriptSort>(
            tooltip: 'Sort transcripts',
            icon: const Icon(Icons.sort_rounded),
            initialValue: controller.sort,
            onSelected: controller.setSort,
            itemBuilder: (_) => const [
              PopupMenuItem(value: TranscriptSort.newest, child: Text('Newest first')),
              PopupMenuItem(value: TranscriptSort.oldest, child: Text('Oldest first')),
              PopupMenuItem(value: TranscriptSort.longest, child: Text('Most words')),
              PopupMenuItem(value: TranscriptSort.title, child: Text('Title (A–Z)')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: controller.setSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Search titles, captions, speakers, sounds...',
                      suffixIcon: controller.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchController.clear();
                                controller.setSearchQuery('');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterChip('All', TranscriptFilter.all, controller),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'With Sound Alerts',
                          TranscriptFilter.withSounds,
                          controller,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Multi-Speaker',
                          TranscriptFilter.multiSpeaker,
                          controller,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: controller.totalCount == 0
                  ? EmptyStateView(
                      icon: Icons.folder_open_rounded,
                      title: 'Your library is empty',
                      message:
                          'Saved live captions stay privately on this device. Start a session to create your first transcript.',
                      actionLabel: 'Start Live Captions',
                      onAction: widget.onStartCaptions,
                    )
                  : items.isEmpty
                      ? EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching transcripts',
                          message:
                              'Try a different keyword or reset the active filter chips above.',
                          actionLabel: 'Clear Filters',
                          onAction: () {
                            _searchController.clear();
                            controller.setSearchQuery('');
                            controller.setFilter(TranscriptFilter.all);
                          },
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final transcript = items[index];
                            return _TranscriptCard(
                              transcript: transcript,
                              highContrast: highContrast,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => TranscriptDetailScreen(
                                      transcriptId: transcript.id,
                                      settingsController: widget.settingsController,
                                      transcriptController: controller,
                                    ),
                                  ),
                                );
                              },
                              onRename: () => _renameDialog(context, transcript),
                              onShare: () => controller.shareTranscript(
                                transcript,
                                includeTimestamps:
                                    widget.settingsController.settings.showTimestamps,
                              ),
                              onDelete: () => _deleteDialog(context, transcript),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    TranscriptFilter filter,
    TranscriptController controller,
  ) {
    final selected = controller.filter == filter;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => controller.setFilter(filter),
    );
  }

  Future<void> _renameDialog(BuildContext context, Transcript transcript) async {
    final controller = TextEditingController(text: transcript.title);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Transcript'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'New name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    );

    if (newName != null && newName.trim().isNotEmpty) {
      await widget.transcriptController.renameTranscript(transcript.id, newName);
    }
  }

  Future<void> _deleteDialog(BuildContext context, Transcript transcript) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transcript?'),
        content: Text(
          '"${transcript.title}" will be permanently removed from this device.',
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
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${transcript.title}"')),
      );
    }
  }
}

class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({
    required this.transcript,
    required this.highContrast,
    required this.onTap,
    required this.onRename,
    required this.onShare,
    required this.onDelete,
  });

  final Transcript transcript;
  final bool highContrast;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transcript.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          Formatters.dateLabel(transcript.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Transcript options',
                    onSelected: (value) {
                      switch (value) {
                        case 'rename':
                          onRename();
                          break;
                        case 'share':
                          onShare();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'rename',
                        child: ListTile(
                          leading: Icon(Icons.drive_file_rename_outline_rounded),
                          title: Text('Rename'),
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
                          title: Text('Delete'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  transcript.previewText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.38,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _MetaPill(
                      icon: Icons.schedule_rounded,
                      text: Formatters.duration(transcript.duration),
                      highContrast: highContrast,
                    ),
                    _MetaPill(
                      icon: Icons.groups_outlined,
                      text: Formatters.pluralize(transcript.speakerCount, 'speaker'),
                      highContrast: highContrast,
                    ),
                    _MetaPill(
                      icon: Icons.text_snippet_outlined,
                      text: Formatters.pluralize(transcript.wordCount, 'word'),
                      highContrast: highContrast,
                    ),
                    if (transcript.soundEventCount > 0)
                      _MetaPill(
                        icon: Icons.notifications_active_outlined,
                        text: Formatters.pluralize(transcript.soundEventCount, 'alert'),
                        highContrast: highContrast,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.text,
    required this.highContrast,
  });

  final IconData icon;
  final String text;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: highContrast ? Border.all(color: scheme.outline) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
