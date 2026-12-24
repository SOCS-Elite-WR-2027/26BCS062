import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../services/permission_service.dart';
import '../state/caption_session_controller.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';

/// Screen 4: Settings for Caption Appearance, Light/Dark/System themes,
/// High Contrast accessibility, Speech & Sound Recognition, Microphone
/// Permissions, Privacy Controls, and Local Data management.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsController,
    required this.transcriptController,
    required this.sessionController,
  });

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final CaptionSessionController sessionController;

  @override
  Widget build(BuildContext context) {
    final settings = settingsController.settings;
    final scheme = Theme.of(context).colorScheme;
    final micState = sessionController.micPermission;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Section 1: Caption Appearance & Live Preview
            const _SectionHeader(title: 'Caption Appearance'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.text_fields_rounded, color: scheme.primary),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Caption Text Size',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${settings.captionFontSize.round()} sp',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Slider(
                      min: AppConstants.minCaptionFontSize,
                      max: AppConstants.maxCaptionFontSize,
                      divisions: 13,
                      value: settings.captionFontSize,
                      label: '${settings.captionFontSize.round()} sp',
                      onChanged: settingsController.setCaptionFontSize,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _SizePresetChip(
                          label: 'Small',
                          size: 16,
                          current: settings.captionFontSize,
                          onTap: () => settingsController.setCaptionFontSize(16),
                        ),
                        _SizePresetChip(
                          label: 'Medium',
                          size: 22,
                          current: settings.captionFontSize,
                          onTap: () => settingsController.setCaptionFontSize(22),
                        ),
                        _SizePresetChip(
                          label: 'Large',
                          size: 28,
                          current: settings.captionFontSize,
                          onTap: () => settingsController.setCaptionFontSize(28),
                        ),
                        _SizePresetChip(
                          label: 'XL',
                          size: 36,
                          current: settings.captionFontSize,
                          onTap: () => settingsController.setCaptionFontSize(36),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: settings.highContrast
                              ? scheme.outline
                              : scheme.outlineVariant,
                          width: settings.highContrast ? 2.0 : 1.0,
                        ),
                      ),
                      child: Text(
                        'Speaker 1: Clear captions make every conversation easier to follow.',
                        style: TextStyle(
                          fontSize: settings.captionFontSize,
                          height: 1.35,
                          fontWeight: settings.highContrast
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Show Timestamps',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Display clock time beside each caption line'),
                      value: settings.showTimestamps,
                      onChanged: settingsController.setShowTimestamps,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Section 2: Theme & Accessibility
            const _SectionHeader(title: 'Theme & Accessibility'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Appearance',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined),
                            label: Text('Dark'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.smartphone_rounded),
                            label: Text('System'),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) =>
                            settingsController.setThemeMode(selection.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(Icons.contrast_rounded, color: scheme.primary),
                      title: const Text(
                        'High Contrast Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Maximizes text contrast, borders, and badge clarity'),
                      value: settings.highContrast,
                      onChanged: settingsController.setHighContrast,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(Icons.vibration_rounded, color: scheme.primary),
                      title: const Text(
                        'Vibration Sound Alerts',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Haptic pulse when knocks, alarms, or loud sounds occur'),
                      value: settings.vibrationAlerts,
                      onChanged: settingsController.setVibrationAlerts,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(Icons.screen_lock_portrait_rounded, color: scheme.primary),
                      title: const Text(
                        'Keep Screen Awake',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Prevent screen sleep while live captions are running'),
                      value: settings.keepScreenOn,
                      onChanged: settingsController.setKeepScreenOn,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Section 3: Speech & Sound Recognition
            const _SectionHeader(title: 'Speech & Sound Recognition'),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(Icons.hearing_rounded, color: scheme.primary),
                      title: const Text(
                        'Non-Speech Sound Recognition',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Detect impacts, knocks, tones, alarms, and loud noise where supported',
                      ),
                      value: settings.soundRecognitionEnabled,
                      onChanged: settingsController.setSoundRecognitionEnabled,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(Icons.groups_rounded, color: scheme.primary),
                      title: const Text(
                        'Auto Speaker Turn Detection',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Switch anonymous Speaker label after a conversation pause',
                      ),
                      value: settings.autoSpeakerSwitch,
                      onChanged: settingsController.setAutoSpeakerSwitch,
                    ),
                    if (settings.autoSpeakerSwitch)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pause threshold',
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${settings.speakerGapSeconds.toStringAsFixed(1)} s',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              min: AppConstants.minSpeakerGapSeconds,
                              max: AppConstants.maxSpeakerGapSeconds,
                              divisions: 14,
                              value: settings.speakerGapSeconds,
                              onChanged: settingsController.setSpeakerGapSeconds,
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(Icons.language_rounded, color: scheme.primary),
                      title: const Text(
                        'Speech Language',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _selectedLocaleLabel(settings.localeId),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showLocalePicker(context),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Section 4: Microphone & Privacy Controls
            const _SectionHeader(title: 'Microphone & Privacy'),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        micState == MicPermissionState.granted
                            ? Icons.mic_rounded
                            : Icons.mic_off_rounded,
                        color: micState == MicPermissionState.granted
                            ? scheme.primary
                            : scheme.error,
                      ),
                      title: const Text(
                        'Microphone Permission',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(_permissionLabel(micState)),
                      trailing: TextButton(
                        onPressed: () async {
                          if (micState == MicPermissionState.granted ||
                              micState == MicPermissionState.permanentlyDenied) {
                            await sessionController.openSystemSettings();
                          } else {
                            await sessionController.requestMicrophonePermission();
                          }
                        },
                        child: Text(
                          micState == MicPermissionState.granted ||
                                  micState == MicPermissionState.permanentlyDenied
                              ? 'App Settings'
                              : 'Allow',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(Icons.visibility_off_rounded, color: scheme.primary),
                      title: const Text(
                        'Private Mode (No Save)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Prevent transcripts from being saved to local history',
                      ),
                      value: settings.privateMode,
                      onChanged: settingsController.setPrivateMode,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(Icons.save_outlined, color: scheme.primary),
                      title: const Text(
                        'Auto-Save Sessions',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Automatically keep sessions when leaving (disabled in Private Mode)',
                      ),
                      value: settings.autoSaveTranscripts && !settings.privateMode,
                      onChanged: settings.privateMode
                          ? null
                          : settingsController.setAutoSaveTranscripts,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(Icons.delete_sweep_outlined, color: scheme.error),
                      title: Text(
                        'Delete All Saved Transcripts',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: scheme.error,
                        ),
                      ),
                      subtitle: Text(
                        '${transcriptController.totalCount} saved locally on this device',
                      ),
                      onTap: transcriptController.totalCount == 0
                          ? null
                          : () => _confirmClearAll(context),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.shield_outlined, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Privacy note: SoundSight stores your transcripts and settings only on your device. No raw audio recordings are saved. Speech-to-text uses Android\'s built-in Speech Recognition service (which may process audio offline or online depending on your device language pack settings).',
                              style: TextStyle(fontSize: 12.5, height: 1.42),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Section 5: About & Reset
            const _SectionHeader(title: 'About'),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text(
                      '${AppConstants.appName} v${AppConstants.appVersion}',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(AppConstants.appTagline),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.restart_alt_rounded),
                    title: const Text(
                      'Reset Preferences to Defaults',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => _confirmResetSettings(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _permissionLabel(MicPermissionState state) {
    return switch (state) {
      MicPermissionState.granted => 'Allowed — ready for live captions & sound alerts',
      MicPermissionState.denied => 'Not allowed — tap Allow to enable microphone',
      MicPermissionState.permanentlyDenied =>
        'Blocked permanently — enable in Android App Settings',
      MicPermissionState.restricted => 'Restricted by device policy',
      MicPermissionState.unknown => 'Status not yet checked',
    };
  }

  String _selectedLocaleLabel(String? localeId) {
    if (localeId == null || localeId.isEmpty) return 'Device default language';
    for (final loc in sessionController.availableLocales) {
      if (loc.localeId == localeId) return '${loc.name} (${loc.localeId})';
    }
    return localeId;
  }

  Future<void> _showLocalePicker(BuildContext context) async {
    await sessionController.loadLocalesIfPossible();
    if (!context.mounted) return;
    final locales = sessionController.availableLocales;
    final current = settingsController.settings.localeId;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Select Speech Language',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      title: const Text('Device default language'),
                      trailing: current == null ? const Icon(Icons.check_rounded) : null,
                      onTap: () {
                        settingsController.setLocaleId(null);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                    if (locales.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Grant microphone permission or enable Android Speech Services to list available languages.',
                        ),
                      ),
                    ...locales.map(
                      (loc) => ListTile(
                        title: Text(loc.name),
                        subtitle: Text(loc.localeId),
                        trailing: current == loc.localeId
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () {
                          settingsController.setLocaleId(loc.localeId);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete all transcripts?'),
        content: const Text(
          'This permanently deletes every saved conversation from this device. This action cannot be undone.',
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
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await transcriptController.clearAllTranscripts();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All saved transcripts deleted')),
      );
    }
  }

  Future<void> _confirmResetSettings(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset preferences?'),
        content: const Text(
          'Restores theme, font size, sound alerts, and privacy settings to their defaults. Saved transcripts are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await settingsController.resetToDefaults();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferences reset to defaults')),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _SizePresetChip extends StatelessWidget {
  const _SizePresetChip({
    required this.label,
    required this.size,
    required this.current,
    required this.onTap,
  });

  final String label;
  final double size;
  final double current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = (current - size).abs() < 1.5;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
