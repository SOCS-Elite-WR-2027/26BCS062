import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/transcript.dart';
import '../services/permission_service.dart';
import '../state/caption_session_controller.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';
import '../widgets/audio_level_meter.dart';
import '../widgets/permission_banner.dart';
import 'transcript_detail_screen.dart';

/// Screen 1: Home dashboard offering instant access to Live Captions,
/// microphone & privacy status, quick accessibility toggles, and recent transcripts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.settingsController,
    required this.transcriptController,
    required this.sessionController,
    required this.onOpenLiveCaptions,
    required this.onOpenLibrary,
    required this.onOpenSettings,
  });

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final CaptionSessionController sessionController;
  final VoidCallback onOpenLiveCaptions;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final settings = settingsController.settings;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = settings.highContrast;
    final recent = transcriptController.allTranscripts.take(3).toList();
    final micGranted = sessionController.micPermission == MicPermissionState.granted;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: highContrast ? scheme.primary : AppColors.navy,
                borderRadius: BorderRadius.circular(11),
                border: highContrast
                    ? Border.all(color: scheme.onSurface, width: 1.5)
                    : null,
              ),
              child: Icon(
                Icons.graphic_eq_rounded,
                color: highContrast ? scheme.onPrimary : AppColors.cyanBright,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Accessible Live Captions',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Open Settings',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Hero card in signature Navy + Cyan + White
            _HeroSessionCard(
              isActive: sessionController.isActive,
              isAmbient: sessionController.isAmbientMonitoring,
              elapsed: sessionController.elapsed,
              soundLevel: sessionController.soundLevel,
              highContrast: highContrast,
              privateMode: settings.privateMode,
              onStartOrResume: () async {
                onOpenLiveCaptions();
                if (!sessionController.isActive) {
                  await sessionController.startLiveCaptions();
                }
              },
              onStartAmbient: () async {
                onOpenLiveCaptions();
                await sessionController.startAmbientMonitor();
              },
            ),
            const SizedBox(height: 14),

            // Permission or Private Mode banners
            if (settings.privateMode) ...[
              StatusBanner(
                icon: Icons.visibility_off_rounded,
                message: 'Private Mode is active. Live captions will not be saved.',
                accentColor: scheme.primary,
                highContrast: highContrast,
                actionLabel: 'Manage',
                onAction: onOpenSettings,
              ),
              const SizedBox(height: 12),
            ],
            if (!micGranted) ...[
              StatusBanner(
                icon: Icons.mic_off_rounded,
                message: sessionController.micPermission ==
                        MicPermissionState.permanentlyDenied
                    ? 'Microphone access is blocked in Android settings.'
                    : 'Allow microphone access to start real-time captions.',
                accentColor: highContrast
                    ? (isDark ? AppColors.hcAmberLight : AppColors.hcAmberDark)
                    : AppColors.warning,
                highContrast: highContrast,
                actionLabel: sessionController.micPermission ==
                        MicPermissionState.permanentlyDenied
                    ? 'Settings'
                    : 'Allow',
                onAction: () async {
                  if (sessionController.micPermission ==
                      MicPermissionState.permanentlyDenied) {
                    await sessionController.openSystemSettings();
                  } else {
                    await sessionController.requestMicrophonePermission();
                  }
                },
              ),
              const SizedBox(height: 12),
            ],

            // Quick overview stats
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.description_outlined,
                    label: 'Saved',
                    value: '${transcriptController.totalCount}',
                    highContrast: highContrast,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.notifications_active_outlined,
                    label: 'Sound Alerts',
                    value: '${transcriptController.totalSoundEvents}',
                    highContrast: highContrast,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.text_fields_rounded,
                    label: 'Text Size',
                    value: '${settings.captionFontSize.round()}pt',
                    highContrast: highContrast,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Quick Accessibility Controls
            Text(
              'Quick Accessibility',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(Icons.contrast_rounded, color: scheme.primary),
                      title: const Text(
                        'High Contrast Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Stronger borders and maximum readability'),
                      value: settings.highContrast,
                      onChanged: settingsController.setHighContrast,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(Icons.hearing_rounded, color: scheme.primary),
                      title: const Text(
                        'Non-Speech Sound Alerts',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Flag knocks, impacts, alarms & loud noise'),
                      value: settings.soundRecognitionEnabled,
                      onChanged: settingsController.setSoundRecognitionEnabled,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.format_size_rounded, color: scheme.primary, size: 22),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Text(
                                  'Caption Text Size',
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5),
                                ),
                              ),
                              Text(
                                '${settings.captionFontSize.round()} sp',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            min: AppConstants.minCaptionFontSize,
                            max: AppConstants.maxCaptionFontSize,
                            divisions: 13,
                            value: settings.captionFontSize,
                            label: '${settings.captionFontSize.round()} sp',
                            onChanged: settingsController.setCaptionFontSize,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Recent Transcripts
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent Transcripts',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: onOpenLibrary,
                  child: const Text(
                    'View All',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (recent.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.subtitles_outlined, color: scheme.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'No saved transcripts yet',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Start live captions to convert conversations into readable, searchable text.',
                              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...recent.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RecentTranscriptTile(
                    transcript: t,
                    highContrast: highContrast,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TranscriptDetailScreen(
                            transcriptId: t.id,
                            settingsController: settingsController,
                            transcriptController: transcriptController,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroSessionCard extends StatelessWidget {
  const _HeroSessionCard({
    required this.isActive,
    required this.isAmbient,
    required this.elapsed,
    required this.soundLevel,
    required this.highContrast,
    required this.privateMode,
    required this.onStartOrResume,
    required this.onStartAmbient,
  });

  final bool isActive;
  final bool isAmbient;
  final Duration elapsed;
  final double soundLevel;
  final bool highContrast;
  final bool privateMode;
  final VoidCallback onStartOrResume;
  final VoidCallback onStartAmbient;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = highContrast
        ? (isDark ? AppColors.hcBlack : AppColors.hcNavy)
        : AppColors.navy;
    final borderColor = highContrast
        ? (isDark ? AppColors.hcCyanLight : AppColors.hcBlack)
        : AppColors.navySurface;
    final accent = highContrast && isDark ? AppColors.hcCyanLight : AppColors.cyanBright;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: highContrast ? 2.5 : 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isActive
                      ? accent.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isActive ? accent : Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isActive ? Icons.circle : Icons.hearing_disabled_rounded,
                      size: 9,
                      color: isActive ? accent : Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isActive
                          ? (isAmbient
                              ? 'AMBIENT MONITOR • ${Formatters.duration(elapsed)}'
                              : 'LIVE • ${Formatters.duration(elapsed)}')
                          : 'READY TO LISTEN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: isActive ? accent : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (privateMode)
                const Tooltip(
                  message: 'Private Mode: not saving',
                  child: Icon(Icons.lock_outline_rounded, color: Colors.white70, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Turn real-life speech into clear captions',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Live speech-to-text, anonymous speaker labels, and on-device sound event alerts built for clarity.',
            style: TextStyle(
              fontSize: 13.8,
              color: Color(0xFFD0E1F2),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          AudioLevelMeter(
            level: soundLevel,
            active: isActive,
            barCount: 24,
            height: 28,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onStartOrResume,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: AppColors.navyDark,
                  minimumSize: const Size(0, 50),
                ),
                icon: Icon(
                  isActive ? Icons.subtitles_rounded : Icons.mic_rounded,
                  size: 21,
                ),
                label: Text(isActive ? 'Open Live View' : 'Start Live Captions'),
              ),
              OutlinedButton.icon(
                onPressed: onStartAmbient,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                  minimumSize: const Size(0, 50),
                ),
                icon: const Icon(Icons.sensors_rounded, size: 19),
                label: const Text('Sound Monitor'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.highContrast,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Icon(icon, color: scheme.primary, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: highContrast ? FontWeight.w700 : FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTranscriptTile extends StatelessWidget {
  const _RecentTranscriptTile({
    required this.transcript,
    required this.highContrast,
    required this.onTap,
  });

  final Transcript transcript;
  final bool highContrast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: highContrast
                      ? Border.all(color: scheme.primary, width: 1.5)
                      : null,
                ),
                child: Icon(Icons.article_outlined, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transcript.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      transcript.previewText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${Formatters.dateLabel(transcript.createdAt)} • ${Formatters.duration(transcript.duration)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
