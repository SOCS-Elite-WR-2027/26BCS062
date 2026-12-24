import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/storage_service.dart';
import 'state/caption_session_controller.dart';
import 'state/settings_controller.dart';
import 'state/transcript_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable clean edge-to-edge rendering on modern Android versions.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final storageService = StorageService();
  final settingsController = SettingsController(storageService: storageService);
  final transcriptController = TranscriptController(storageService: storageService);
  final sessionController = CaptionSessionController(
    settingsController: settingsController,
    transcriptController: transcriptController,
  );

  // Hydrate persisted user preferences, transcripts, and current mic permission.
  await Future.wait([
    settingsController.load(),
    transcriptController.load(),
    sessionController.refreshPermissionStatus(),
  ]);

  runApp(
    SoundSightApp(
      settingsController: settingsController,
      transcriptController: transcriptController,
      sessionController: sessionController,
    ),
  );
}
