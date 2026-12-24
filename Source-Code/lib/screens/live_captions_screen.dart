import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/caption_entry.dart';
import '../services/permission_service.dart';
import '../state/caption_session_controller.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';
import '../widgets/audio_level_meter.dart';
import '../widgets/caption_bubble.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/permission_banner.dart';
import '../widgets/sound_event_chip.dart';
import '../widgets/speaker_badge.dart';
import 'transcript_detail_screen.dart';

/// Screen 2: Live Captions workspace with real-time speech-to-text, anonymous
/// speaker labeling controls, non-speech sound alerts, live font adjustment,
/// error/permission handling, privacy protection, and session saving.
class LiveCaptionsScreen extends StatefulWidget {
  const LiveCaptionsScreen({
    super.key,
    required this.settingsController,
    required this.transcriptController,
    required this.sessionController,
  });

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final CaptionSessionController sessionController;

  @override
  State<LiveCaptionsScreen> createState() => _LiveCaptionsScreenState();
}

class _LiveCaptionsScreenState extends State<LiveCaptionsScreen> {
  final ScrollController _scrollController = ScrollController();
  int _lastRenderedItemCount = 0;

  @override
  void initState() {
    super.initState();
    widget.sessionController.addListener(_handleSessionTick);
  }

  @override
  void dispose() {
    widget.sessionController.removeListener(_handleSessionTick);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSessionTick() {
    final total = widget.sessionController.entries.length +
        (widget.sessionController.partialText.isNotEmpty ? 1 : 0);
    if (total != _lastRenderedItemCount) {
      _lastRenderedItemCount = total;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.sessionController;
    final settings = widget.settingsController.settings;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = settings.highContrast;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Live Captions'),
            Text(
              session.isListening
                  ? 'Listening • ${Formatters.duration(session.elapsed)}'
                  : session.isAmbientMonitoring
                      ? 'Ambient Sound Monitor • ${Formatters.duration(session.elapsed)}'
                      : 'Paused',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: session.isActive ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Decrease text size',
            onPressed: settings.captionFontSize <= AppConstants.minCaptionFontSize
                ? null
                : () => widget.settingsController
                    .setCaptionFontSize(settings.captionFontSize - 2),
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          IconButton(
            tooltip: 'Increase text size',
            onPressed: settings.captionFontSize >= AppConstants.maxCaptionFontSize
                ? null
                : () => widget.settingsController
                    .setCaptionFontSize(settings.captionFontSize + 2),
            icon: const Icon(Icons.text_increase_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Session actions',
            onSelected: (value) async {
              switch (value) {
                case 'note':
                  await _showAddNoteDialog(context);
                  break;
                case 'save':
                  await _saveSession(context);
                  break;
                case 'ambient':
                  await session.startAmbientMonitor();
                  break;
                case 'clear':
                  await _confirmClearSession(context);
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'note',
                child: ListTile(
                  leading: Icon(Icons.edit_note_rounded),
                  title: Text('Add manual caption note'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'ambient',
                child: ListTile(
                  leading: Icon(Icons.sensors_rounded),
                  title: Text('Ambient sound monitor'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'save',
                enabled: session.hasUnsavedContent && !settings.privateMode,
                child: const ListTile(
                  leading: Icon(Icons.bookmark_add_outlined),
                  title: Text('Save transcript'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'clear',
                enabled: session.hasUnsavedContent,
                child: const ListTile(
                  leading: Icon(Icons.delete_outline_rounded),
                  title: Text('Clear live view'),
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
            // Compact live level & speaker header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                children: [
                  // Audio meter + mode badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: highContrast
                            ? scheme.outline
                            : (session.isActive
                                ? scheme.primary.withValues(alpha: 0.45)
                                : scheme.outlineVariant),
                        width: highContrast ? 2.0 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: session.isActive ? scheme.primary : scheme.outline,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AudioLevelMeter(
                            level: session.soundLevel,
                            active: session.isActive,
                            barCount: 20,
                            height: 24,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          settings.privateMode ? 'No-Save' : 'On-Device',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: settings.privateMode
                                ? (isDark ? AppColors.warningBright : AppColors.warning)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Speaker quick-switch row
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Center(
                            child: Text(
                              'Speaker:',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        for (var id = 1; id <= AppConstants.maxQuickSpeakers; id++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: SpeakerBadge(
                              speakerId: id,
                              highContrast: highContrast,
                              selected: session.activeSpeakerId == id,
                              onTap: () => session.setActiveSpeaker(id),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Error / permission / latest sound event banners
                  if (session.errorMessage != null) ...[
                    const SizedBox(height: 10),
                    StatusBanner(
                      icon: Icons.error_outline_rounded,
                      message: session.errorMessage!,
                      accentColor: scheme.error,
                      highContrast: highContrast,
                      actionLabel: session.micPermission ==
                              MicPermissionState.permanentlyDenied
                          ? 'Open Settings'
                          : null,
                      onAction: session.micPermission ==
                              MicPermissionState.permanentlyDenied
                          ? session.openSystemSettings
                          : null,
                      onDismiss: session.clearError,
                    ),
                  ],
                  if (session.latestSoundEvent != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SoundEventChip(
                            type: session.latestSoundEvent!.type,
                            confidence: session.latestSoundEvent!.confidence,
                            highContrast: highContrast,
                            showUrgentPulse: true,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          tooltip: 'Dismiss sound alert',
                          onPressed: session.dismissSoundAlert,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const Divider(height: 1),

            // Main scrollable caption feed
            Expanded(
              child: session.entries.isEmpty && session.partialText.isEmpty
                  ? EmptyStateView(
                      icon: session.isAmbientMonitoring
                          ? Icons.sensors_rounded
                          : Icons.subtitles_outlined,
                      title: session.isListening
                          ? 'Listening for speech...'
                          : session.isAmbientMonitoring
                              ? 'Monitoring surrounding sounds...'
                              : 'Ready to caption',
                      message: session.isListening
                          ? 'Spoken words appear here in real time. Tap any speaker badge above to switch anonymous labels.'
                          : session.isAmbientMonitoring
                              ? 'Significant non-speech sounds such as knocks, impacts, tones, or loud noise will appear here.'
                              : 'Tap Start to begin live speech-to-text captions, or use Sound Monitor for non-speech alerts.',
                      actionLabel: session.isActive ? null : 'Add Manual Note',
                      onAction: session.isActive ? null : () => _showAddNoteDialog(context),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: session.entries.length +
                          (session.partialText.isNotEmpty ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index < session.entries.length) {
                          final entry = session.entries[index];
                          return CaptionBubble(
                            entry: entry,
                            captionFontSize: settings.captionFontSize,
                            showTimestamp: settings.showTimestamps,
                            highContrast: highContrast,
                            onTap: entry.isSoundEvent
                                ? null
                                : () => _showEditLiveEntryDialog(context, entry),
                          );
                        }

                        // Active partial (in-progress) speech line
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer
                                  .withValues(alpha: highContrast ? 1.0 : 0.55),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: scheme.primary,
                                width: highContrast ? 2.2 : 1.4,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    SpeakerBadge(
                                      speakerId: session.activeSpeakerId,
                                      highContrast: highContrast,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Live...',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  session.partialText,
                                  style: TextStyle(
                                    fontSize: settings.captionFontSize,
                                    height: 1.38,
                                    fontWeight: FontWeight.w500,
                                    fontStyle: FontStyle.italic,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Bottom ergonomic action dock
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: isDark ? scheme.surfaceContainerLow : AppColors.white,
                border: Border(
                  top: BorderSide(
                    color: highContrast ? scheme.outline : scheme.outlineVariant,
                    width: highContrast ? 1.8 : 1.0,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (session.isActive) {
                          await session.stopSession();
                        } else {
                          await session.startLiveCaptions();
                        }
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        backgroundColor: session.isActive ? scheme.error : scheme.primary,
                        foregroundColor: session.isActive ? scheme.onError : scheme.onPrimary,
                      ),
                      icon: Icon(
                        session.isActive ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 24,
                      ),
                      label: Text(
                        session.isActive ? 'Stop Listening' : 'Start Captions',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.outlined(
                    tooltip: 'Add note',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(52, 54),
                      side: BorderSide(
                        color: scheme.outline,
                        width: highContrast ? 2.0 : 1.0,
                      ),
                    ),
                    onPressed: () => _showAddNoteDialog(context),
                    icon: const Icon(Icons.edit_note_rounded),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: settings.privateMode
                        ? 'Disabled in Private Mode'
                        : 'Save transcript',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(52, 54),
                    ),
                    onPressed: session.hasUnsavedContent && !settings.privateMode
                        ? () => _saveSession(context)
                        : null,
                    icon: const Icon(Icons.save_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveSession(BuildContext context) async {
    final titleController = TextEditingController(
      text: Formatters.defaultTranscriptTitle(DateTime.now()),
    );
    final chosenTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save Transcript'),
        content: TextField(
          controller: titleController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Transcript name',
            hintText: 'e.g., Doctor Visit, Lecture Notes',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(titleController.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (chosenTitle == null || !context.mounted) return;
    final saved = await widget.sessionController.saveCurrentSession(title: chosenTitle);
    if (!context.mounted) return;

    if (saved != null) {
      widget.sessionController.resetSessionBuffer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "${saved.title}"'),
          action: SnackBarAction(
            label: 'Open',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TranscriptDetailScreen(
                    transcriptId: saved.id,
                    settingsController: widget.settingsController,
                    transcriptController: widget.transcriptController,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  Future<void> _confirmClearSession(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear live captions?'),
        content: const Text(
          'This clears the current on-screen session without saving it to your library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.sessionController.resetSessionBuffer();
    }
  }

  Future<void> _showAddNoteDialog(BuildContext context) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add note (Speaker ${widget.sessionController.activeSpeakerId})'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Type text to add into the live transcript...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (text != null && text.trim().isNotEmpty) {
      widget.sessionController.addManualNote(text);
    }
  }

  Future<void> _showEditLiveEntryDialog(
    BuildContext context,
    CaptionEntry entry,
  ) async {
    final controller = TextEditingController(text: entry.text);
    var selectedSpeaker = entry.speakerId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Caption'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Caption text'),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Anonymous speaker label',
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
                        selected: selectedSpeaker == id,
                        onTap: () => setDialogState(() => selectedSpeaker = id),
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
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      widget.sessionController.editLiveEntry(
        entry.id,
        controller.text,
        speakerId: selectedSpeaker,
      );
    }
  }
}
