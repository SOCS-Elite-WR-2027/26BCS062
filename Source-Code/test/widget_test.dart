import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soundsight/app.dart';
import 'package:soundsight/models/app_settings.dart';
import 'package:soundsight/models/caption_entry.dart';
import 'package:soundsight/models/sound_event.dart';
import 'package:soundsight/models/transcript.dart';
import 'package:soundsight/services/storage_service.dart';
import 'package:soundsight/state/caption_session_controller.dart';
import 'package:soundsight/state/settings_controller.dart';
import 'package:soundsight/state/transcript_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Models & Serialization', () {
    test('AppSettings clamps bounds and round-trips through JSON', () {
      const original = AppSettings(
        themeMode: ThemeMode.dark,
        highContrast: true,
        captionFontSize: 99, // should clamp to 42
        speakerGapSeconds: 0.2, // should clamp to 1.0
        privateMode: true,
        soundRecognitionEnabled: false,
      );

      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.highContrast, isTrue);
      expect(restored.captionFontSize, 42);
      expect(restored.speakerGapSeconds, 1.0);
      expect(restored.privateMode, isTrue);
      expect(restored.soundRecognitionEnabled, isFalse);
    });

    test('Transcript computes stats, search match, export, and round-trips', () {
      final now = DateTime(2026, 12, 24, 10, 30);
      final transcript = Transcript(
        id: 'tx-1',
        title: 'Clinic Appointment',
        createdAt: now,
        updatedAt: now,
        durationMs: 95000,
        entries: [
          CaptionEntry(
            id: 'e1',
            text: 'Good morning, how are you feeling today?',
            speakerId: 1,
            timestamp: now,
          ),
          CaptionEntry(
            id: 'e2',
            text: 'Knock / Tap',
            speakerId: 0,
            timestamp: now.add(const Duration(seconds: 5)),
            isSoundEvent: true,
            soundEventType: SoundEventType.doorKnock,
            soundConfidence: 0.85,
          ),
          CaptionEntry(
            id: 'e3',
            text: 'Much better, thank you doctor.',
            speakerId: 2,
            timestamp: now.add(const Duration(seconds: 9)),
          ),
        ],
      );

      expect(transcript.speakerCount, 2);
      expect(transcript.soundEventCount, 1);
      expect(transcript.wordCount, 12);
      expect(transcript.matchesQuery('doctor'), isTrue);
      expect(transcript.matchesQuery('knock'), isTrue);
      expect(transcript.matchesQuery('unrelated'), isFalse);

      final exported = transcript.toExportText(includeTimestamps: true);
      expect(exported, contains('Clinic Appointment'));
      expect(exported, contains('Speaker 1: Good morning'));
      expect(exported, contains('[Sound: Knock / Tap]'));

      final roundTrip = Transcript.fromJson(transcript.toJson());
      expect(roundTrip.entries.length, 3);
      expect(roundTrip.entries[1].soundEventType, SoundEventType.doorKnock);
    });
  });

  group('TranscriptController CRUD & Filtering', () {
    test('saves, searches, renames, edits, reassigns, and deletes transcripts', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs: prefs);
      final controller = TranscriptController(storageService: storage);
      await controller.load();

      final saved = await controller.saveNewTranscript(
        title: 'Team Sync',
        startedAt: DateTime(2026, 12, 24, 9, 0),
        duration: const Duration(minutes: 2),
        entries: [
          CaptionEntry(
            id: 'c1',
            text: 'Welcome everyone to the morning standup',
            speakerId: 1,
            timestamp: DateTime(2026, 12, 24, 9, 0),
          ),
          CaptionEntry(
            id: 'c2',
            text: 'Alarm / Alert Tone',
            speakerId: 0,
            timestamp: DateTime(2026, 12, 24, 9, 1),
            isSoundEvent: true,
            soundEventType: SoundEventType.alarmAlert,
          ),
        ],
      );

      expect(controller.totalCount, 1);
      expect(controller.totalSoundEvents, 1);

      await controller.renameTranscript(saved.id, 'Daily Standup');
      expect(controller.byId(saved.id)?.title, 'Daily Standup');

      await controller.editEntry(
        transcriptId: saved.id,
        entryId: 'c1',
        newText: 'Updated standup agenda',
        newSpeakerId: 2,
      );
      final updatedEntry = controller.byId(saved.id)!.entries.first;
      expect(updatedEntry.text, 'Updated standup agenda');
      expect(updatedEntry.speakerId, 2);
      expect(updatedEntry.isEdited, isTrue);

      await controller.addManualEntry(
        transcriptId: saved.id,
        text: 'Added follow-up note',
        speakerId: 3,
      );
      expect(controller.byId(saved.id)!.entries.length, 3);

      controller.setSearchQuery('agenda');
      expect(controller.filteredTranscripts.length, 1);
      controller.setSearchQuery('not-present');
      expect(controller.filteredTranscripts, isEmpty);
      controller.setSearchQuery('');

      controller.setFilter(TranscriptFilter.withSounds);
      expect(controller.filteredTranscripts.length, 1);
      controller.setFilter(TranscriptFilter.all);

      await controller.deleteEntry(transcriptId: saved.id, entryId: 'c2');
      expect(controller.byId(saved.id)!.entries.length, 2);

      await controller.deleteTranscript(saved.id);
      expect(controller.totalCount, 0);
    });
  });

  group('SoundSight UI Navigation & Accessibility', () {
    testWidgets('renders all four primary screens and toggles high contrast',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs: prefs);
      final settings = SettingsController(storageService: storage);
      final transcripts = TranscriptController(storageService: storage);
      final session = CaptionSessionController(
        settingsController: settings,
        transcriptController: transcripts,
      );

      await settings.load();
      await transcripts.load();

      await tester.pumpWidget(
        SoundSightApp(
          settingsController: settings,
          transcriptController: transcripts,
          sessionController: session,
        ),
      );
      await tester.pumpAndSettle();

      // Home screen visible
      expect(find.text('SoundSight'), findsOneWidget);
      expect(find.text('Start Live Captions'), findsOneWidget);

      // Navigate to Live Captions
      await tester.tap(find.text('Captions'));
      await tester.pumpAndSettle();
      expect(find.text('Live Captions'), findsOneWidget);
      expect(find.text('Start Captions'), findsOneWidget);

      // Navigate to Transcript Library
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('Transcript Library'), findsOneWidget);
      expect(find.text('Your library is empty'), findsOneWidget);

      // Navigate to Settings and verify High Contrast toggle
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('CAPTION APPEARANCE'), findsOneWidget);

      await settings.setHighContrast(true);
      await tester.pumpAndSettle();
      expect(settings.settings.highContrast, isTrue);

      await settings.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(settings.settings.themeMode, ThemeMode.dark);

      session.dispose();
    });
  });
}
