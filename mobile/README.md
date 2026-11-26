# Solstice Mobile (iOS & Android)

The companion **iOS & Android** edition of **Solstice** — built with **Flutter** for 60/120fps frosted-glass atmospheres and **100% native real-time procedural stereo audio DSP engines** on both platforms:

- **iOS Native DSP** (`ios/Runner/AppDelegate.swift`): Real-time `AVAudioEngine` + `AVAudioSourceNode` with background audio (`UIBackgroundModes: audio`), 7 channels (*Rain*, *Wind*, *Ocean*, *Hearth*, *Evolving 4-Chord Harmonic Pad*, *Sparse Felt Notes*, *40Hz Focus Pulse*), algorithmic stereo hall reverb, breath-synced lowpass swell, and Tibetan singing bowl chime.
- **Android Native DSP** (`android/app/src/main/kotlin/com/solstice/studio/solstice_mobile/SolsticeAudioEngine.kt`): Dedicated high-priority `AudioTrack` (`ENCODING_PCM_FLOAT`, 44.1kHz stereo) running the identical 7-channel procedural synthesis & stereo hall reverb graph.
- **Zero third-party audio or storage plugins**: Local JSON persistence for sessions, preferences, custom soundscape presets, and parked thoughts works offline out of the box.

## Running on iOS

```bash
cd SolsticeMobile
flutter run -d ios
# Or open in Xcode for physical iPhone/iPad signing:
open ios/Runner.xcworkspace
```

## Running on Android

```bash
cd SolsticeMobile
flutter run -d android
# Or build a release APK:
flutter build apk --release
```

*(Note: Android Gradle builds require Java 17–24 configured via `flutter config --jdk-dir=<JDK_PATH>` or Android Studio's bundled JBR.)*
