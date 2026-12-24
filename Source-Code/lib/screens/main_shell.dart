import 'package:material_ui/material_ui.dart';

import '../state/caption_session_controller.dart';
import '../state/settings_controller.dart';
import '../state/transcript_controller.dart';
import 'home_screen.dart';
import 'live_captions_screen.dart';
import 'settings_screen.dart';
import 'transcript_library_screen.dart';

/// Root Material 3 NavigationBar shell connecting the four primary SoundSight
/// screens: Home, Live Captions, Transcript Library, and Settings.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.settingsController,
    required this.transcriptController,
    required this.sessionController,
  });

  final SettingsController settingsController;
  final TranscriptController transcriptController;
  final CaptionSessionController sessionController;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh microphone permission status in case the user changed it in Android Settings.
      widget.sessionController.refreshPermissionStatus();
    }
  }

  void _goTo(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.settingsController,
        widget.transcriptController,
        widget.sessionController,
      ]),
      builder: (context, _) {
        final screens = [
          HomeScreen(
            settingsController: widget.settingsController,
            transcriptController: widget.transcriptController,
            sessionController: widget.sessionController,
            onOpenLiveCaptions: () => _goTo(1),
            onOpenLibrary: () => _goTo(2),
            onOpenSettings: () => _goTo(3),
          ),
          LiveCaptionsScreen(
            settingsController: widget.settingsController,
            transcriptController: widget.transcriptController,
            sessionController: widget.sessionController,
          ),
          TranscriptLibraryScreen(
            settingsController: widget.settingsController,
            transcriptController: widget.transcriptController,
            onStartCaptions: () => _goTo(1),
          ),
          SettingsScreen(
            settingsController: widget.settingsController,
            transcriptController: widget.transcriptController,
            sessionController: widget.sessionController,
          ),
        ];

        final liveActive = widget.sessionController.isActive;
        final highContrast = widget.settingsController.settings.highContrast;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: highContrast ? scheme.outline : scheme.outlineVariant,
                  width: highContrast ? 2.0 : 1.0,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _goTo,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: liveActive,
                    backgroundColor: scheme.primary,
                    smallSize: 9,
                    child: const Icon(Icons.subtitles_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: liveActive,
                    backgroundColor: scheme.primary,
                    smallSize: 9,
                    child: const Icon(Icons.subtitles_rounded),
                  ),
                  label: 'Captions',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder_rounded),
                  label: 'Library',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
