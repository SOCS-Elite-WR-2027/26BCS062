# SoundSight

**SoundSight** is an Android accessibility application built with **Flutter** and **Dart** that converts real-life conversations into large, readable, searchable text captions for deaf and hard-of-hearing users.

## Release APK

The compiled release APK is placed in the project root `apk/` folder:

- `apk/SoundSight.apk`

Install on a connected Android device (API 24 / Android 7.0+):

```powershell
adb install -r apk\SoundSight.apk
```

> **Signing note:** Local release builds use the Flutter debug signing keystore for easy sideload testing. Configure a production keystore in `Source-Code/android/app/build.gradle.kts` before publishing to the Google Play Store.

---

## Features

- **Live Speech-to-Text Captions** — Real-time continuous captioning with partial (in-progress) and finalized speech lines using Android's system speech recognition service (`speech_to_text`). Includes automatic silence-timeout recovery and clear error handling when network/offline packs or speech services are unavailable.
- **Anonymous Speaker Labels** — Colorblind-safe anonymous badges (`Speaker 1`–`Speaker 4`) with automatic pause-based turn switching (configurable 1–8 s gap), instant manual quick-switch buttons during live conversations, and post-session speaker reassignment. No names or voiceprints are stored.
- **Non-Speech Sound Recognition (where supported)** — Dual-mode on-device acoustic analysis that never contests Android's microphone:
  - *Companion envelope mode* while speech recognition is active (analyzes real-time sound level dynamics to detect sharp impacts/claps, repeated knocks, sustained loud sounds, and elevated noise).
  - *Standalone Ambient Sound Monitor mode* (`record` PCM 16-bit 16 kHz stream with RMS dB, zero-crossing rate, crest factor, and Goertzel band energy) when speech captions are paused or unavailable, classifying knocks, claps/impacts, alarms/alerts, bells/ringtones, music/tones, loud sounds, and elevated noise.
  - Optional haptic/vibration alerts when important sounds occur.
- **Transcript Saving & Searching** — Save live sessions locally with custom titles, search across titles/captions/speakers/sound alerts, filter by **All**, **With Sound Alerts**, or **Multi-Speaker**, and sort by newest, oldest, word count, or title.
- **Transcript Editing, Renaming & Deletion** — Rename saved conversations, edit individual caption lines, reassign speaker labels, add manual notes, delete individual lines or whole transcripts, copy to clipboard, or share/export formatted text.
- **Adjustable Caption Text Size** — Smooth slider (`16–42 sp`), quick presets (**Small / Medium / Large / XL**), quick `A−` / `A+` buttons on the Live Captions toolbar, and a live preview inside Settings.
- **Light, Dark & System Themes** — Modern Material 3 interface designed around **Navy**, **Cyan**, and **White**.
- **High Contrast Accessibility** — Dedicated high-contrast Light and Dark color schemes with pure backgrounds, bold typography, crisp borders, and distinct speaker/sound badges.
- **Microphone Permission & Privacy Controls** — Runtime permission checks and requests, permanent-denial detection with **App Settings** redirection, **Private Mode (No Save)**, toggleable **Auto-Save**, **Delete All Saved Transcripts**, and clear on-device privacy information. Raw audio recordings are never saved.

---

## Main Screens

1. **Home** — Live session status hero card with audio level meter, quick **Start Live Captions** and **Sound Monitor** actions, mic/privacy status banners, stats, quick accessibility toggles, and recent transcripts.
2. **Live Captions** — Real-time caption feed, partial speech bubble, anonymous speaker quick-switch bar, audio meter, non-speech sound alert banners, quick font resizing, manual note entry, and Start/Stop/Save controls.
3. **Transcript Library** — Full-text search, filter chips, sort options, and transcript cards with rename, share/export, and delete actions.
4. **Settings** — Caption appearance & live preview, theme switcher, High Contrast toggle, vibration alerts, keep-screen-awake toggle, sound recognition & speaker auto-switch controls, speech language picker, microphone permission status, privacy controls, and local data deletion.

Additional screen: **Transcript Detail & Editor** — In-transcript search, line-by-line editing, speaker reassignment, manual line addition, copy, share/export, and deletion.

---

## Project Structure

```text
SoundSight/
├── apk/
│   └── SoundSight.apk                 # Compiled release APK
├── Source-Code/
│   ├── android/                       # Android Gradle, manifest, adaptive icon
│   ├── lib/
│   │   ├── main.dart                  # Entry point & state hydration
│   │   ├── app.dart                   # MaterialApp & theme bindings
│   │   ├── core/
│   │   │   ├── constants/             # Color tokens & app constants
│   │   │   ├── theme/                 # Material 3 Light/Dark/High-Contrast themes
│   │   │   └── utils/                 # Date, duration, title, plural formatters
│   │   ├── models/                    # CaptionEntry, Transcript, AppSettings, SoundEvent
│   │   ├── services/                  # Permission, Speech, SoundClassifier, Storage
│   │   ├── state/                     # Settings, Transcript, CaptionSession controllers
│   │   ├── widgets/                   # Reusable accessible UI components
│   │   └── screens/                   # Home, Live, Library, Detail, Settings, MainShell
│   ├── test/
│   │   └── widget_test.dart           # Unit & widget tests
│   └── pubspec.yaml                   # Dependencies & project metadata
└── README.md
```

---

## Development Environment & Setup

Tools installed and verified on this machine during setup:

- **Flutter SDK:** `3.50.4` (stable) — `C:\dev\flutter`
- **Dart SDK:** `3.14.4` (bundled with Flutter)
- **JDK:** Eclipse Temurin OpenJDK `17.0.21.1` — `C:\dev\jdk-17`
- **Android SDK:** `C:\dev\android-sdk` (`platform-tools`, `platforms;android-35`, `platforms;android-36`, `build-tools;35.0.0`, `build-tools;36.0.0`)

### Build & Run Locally

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter build apk --release
Copy-Item build\app\outputs\flutter-apk\app-release.apk ..\apk\SoundSight.apk -Force
```

### Android Requirements & Permissions

- **Minimum Android version:** Android 7.0 (API 24)
- **Compile SDK / Target SDK:** API 37 / API 36
- **Permissions declared in `AndroidManifest.xml`:**
  - `RECORD_AUDIO` — required for live captions and ambient sound recognition.
  - `VIBRATE` — optional haptic pulse alerts for urgent sounds.
  - `INTERNET` — used only if the device's system speech recognition service requires online recognition when no offline language pack is installed.
- **`<queries>` entry:** declares `android.speech.RecognitionService` so Android 11+ (API 30+) can discover installed speech recognition engines.

---

## Key Packages

- `speech_to_text` — Live on-device/system speech-to-text recognition.
- `record` — Raw PCM 16 kHz audio stream for standalone Ambient Sound Monitor mode.
- `permission_handler` — Runtime microphone permission management.
- `shared_preferences` — Local persistence for transcripts and accessibility preferences.
- `share_plus` — Native Android share sheet for exporting transcripts.
- `wakelock_plus` — Optional keep-screen-on behavior while live captioning.
- `uuid` — Unique IDs for transcripts and caption entries.

---

## Limitations & Notes

- **Speaker labeling** is anonymous and pause/turn-based (with quick manual switching and editing) rather than neural biometric voiceprint diarization, preserving privacy and offline reliability.
- **Non-speech sound recognition** uses lightweight on-device acoustic analysis (`mic-envelope` during speech recognition, Goertzel spectral bands/ZCR/crest-factor during Ambient Sound Monitor mode). Accuracy varies by microphone hardware and background noise.
- **Speech recognition availability** depends on the Android device having a compatible `RecognitionService` (such as Google Speech Services) enabled. On devices without one, SoundSight shows a clear notice and still supports Ambient Sound Monitor and manual caption notes.
