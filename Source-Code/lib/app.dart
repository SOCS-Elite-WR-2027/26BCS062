import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell.dart';
import 'state/caption_session_controller.dart';
import 'state/settings_controller.dart';
import 'state/transcript_controller.dart';

/// Top-level SoundSight widget binding themes, high contrast mode, and controllers.
class SoundSightApp extends StatelessWidget {
  const SoundSightApp({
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
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final settings = settingsController.settings;
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: AppTheme.buildLight(highContrast: settings.highContrast),
          darkTheme: AppTheme.buildDark(highContrast: settings.highContrast),
          home: MainShell(
            settingsController: settingsController,
            transcriptController: transcriptController,
            sessionController: sessionController,
          ),
        );
      },
    );
  }
}
