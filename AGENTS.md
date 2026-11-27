# AGENTS.md — Solstice Engineering Guide

This guide provides architectural invariants, design conventions, and build/test workflows for coding agents and contributors working in the **Solstice** multi-platform repository (`macos/` + `mobile/`).

---

## 1. Repository Layout

- **`macos/`** — Native macOS app (Swift 6 strict concurrency, SwiftUI, AppKit, `AVAudioEngine`, zero SPM dependencies).
  - Entry point: `macos/Sources/Solstice/SolsticeApp.swift`
  - State: `macos/Sources/Solstice/State/SolsticeViewModel.swift` (`@Observable @MainActor`)
  - DSP engine: `macos/Sources/Solstice/Audio/SoundscapeEngine.swift`
  - Models & persistence: `macos/Sources/Solstice/Models/{Atmosphere.swift,SessionModels.swift}`
  - Views: `macos/Sources/Solstice/Views/`
  - Packaging & icons: `macos/Scripts/{build_app.sh,generate_icon.swift}`
- **`mobile/`** — Flutter UI targeting **iOS & Android** with **100% native platform audio DSP engines** (zero third-party pub packages beyond `flutter` + `cupertino_icons`).
  - Shared Flutter code: `mobile/lib/` (`models/`, `services/native_bridge.dart`, `state/solstice_controller.dart`, `widgets/`, `screens/`, `main.dart`)
  - iOS native DSP & MethodChannel: `mobile/ios/Runner/AppDelegate.swift` (kept in `AppDelegate.swift` so no manual `project.pbxproj` edits are required)
  - Android native DSP & MethodChannel: `mobile/android/app/src/main/kotlin/com/solstice/studio/solstice_mobile/{MainActivity.kt,SolsticeAudioEngine.kt}`
  - Mobile icon generator: `mobile/scripts/generate_mobile_icons.swift`

---

## 2. Visual Design System — "Liquid Glass & Swiss Horology"

Maintain visual parity across `macos/` and `mobile/` when making UI changes:

- **Directional Specular Liquid Glass**: Avoid flat uniform `1px` gray outlines. Use top-left lit specular rims (`white 28%` → `accent 12%` → `white 3%` → `accent 15%`) via `.liquidGlass(...)` in `macos/Sources/Solstice/Views/LiquidGlassStyle.swift` and `GlassSurface` in `mobile/lib/widgets/glass_surface.dart`.
- **Typography Pairing**:
  - Editorial serif (`design: .serif` on Apple, `solsticeSerifStyle` on Flutter) for atmosphere names, section headings, poetic cues (*"drag ring to sculpt"*, *"Set a quiet intention…"*), and breathwork prompts.
  - Ultra-light tabular numerals (`monospacedDigit()` / `FontFeature.tabularFigures()`) for timers and metrics.
  - Whisper-spaced uppercase small labels (`tracking 3.4`) for mode headers.
- **Borderless Mode Strips**: Preset selectors (*Focus · Deep Work · Rest · Open Flow*, breath patterns, rhythm sub-tabs) float cleanly with a glowing hairline underline rather than outer pill cages.
- **Horological Dial Alignment**: On macOS (`FocusTimerView.swift`) and mobile (`focus_screen.dart`), keep the luminous progress ribbon diameter matched exactly to `ringR * 2` and rotate sweep gradients by `-π/2` so there is never a gradient seam jump.
- **macOS Window Proportions**: Keep `minWidth: 820, minHeight: 620`, apply `.fixedSize(horizontal: true, vertical: false)` on top tab labels and atmosphere dock pills so labels never truncate, and keep `FocusTimerView` / `BreatheView` compact enough that the bottom dock never clips at minimum height.

---

## 3. Procedural Audio DSP Invariants

The exact same 7-channel stereo DSP graph is implemented natively in **three places** — keep channel order, chord voicings, and filter behavior synchronized when editing audio features:

1. `macos/Sources/Solstice/Audio/SoundscapeEngine.swift`
2. `mobile/ios/Runner/AppDelegate.swift` (`SolsticeIOSAudioEngine`)
3. `mobile/android/app/src/main/kotlin/com/solstice/studio/solstice_mobile/SolsticeAudioEngine.kt`

### Non-Negotiable Audio Thread Rules
- **Zero heap allocations on the render thread**: Pre-allocate all reverb delay lines (`6` stereo-spread comb filters + `3` allpass diffusers per channel) and voice structs before `engine.start()` / `AudioTrack.play()`.
- **Click-free parameter smoothing**: Apply per-sample one-pole smoothing (`~80ms` for channel/master gains, `~1.45s` for evolving 4-chord frequency glides, `~180ms` for breath modulation).
- **Soft-clipping safety**: Always pass the summed stereo bus through `tanh(mix * 1.12) * 0.88` so pushing all 7 faders to 100% stays warm and never clips.
- **Channel index ordering** (for faders & telemetry arrays of length `7`):
  `0: rain`, `1: wind`, `2: ocean`, `3: fire`, `4: pad`, `5: felt`, `6: pulse`.

### Mobile Native Platform Channel Contract (`com.solstice.studio/native`)
Implemented identically on iOS (`AppDelegate.swift` via `registrar(forPlugin:)`) and Android (`MainActivity.kt`):
- `updateAudio(Map)`: `{ rain, wind, ocean, fire, pad, felt, pulse, masterVolume, isMuted, chords: List<List<Double>>(4x4), feltScale: List<Double>(8), breathModulation: Double }`
- `playChime()`: Triggers the multi-partial Tibetan singing bowl routed into the stereo hall reverb.
- `getLevels() -> Map`: `{ rms: Double, channels: List<Double>(7) }`
- `getStoragePath() -> String`: Platform app-data directory (`Application Support/Solstice` on iOS, `filesDir/Solstice` on Android).

---

## 4. Persistence Schema

Both macOS and mobile persist offline JSON in `Solstice/sessions.json` and `Solstice/preferences.json`:
- Always use `decodeIfPresent` / null-safe defaults when adding new preference fields so existing user files upgrade cleanly without data loss.
- Welcome sample sessions carry `isSample: true` and are automatically cleared the moment a user completes their first real focus block.

---

## 5. Build, Test, and Verification Commands

### macOS
```bash
cd macos
./Scripts/build_app.sh
codesign --verify --deep --strict build/Solstice.app
plutil -lint build/Solstice.app/Contents/Info.plist
```
- `build_app.sh` redirects `CLANG_MODULE_CACHE_PATH` and `SWIFTPM_MODULECACHE_OVERRIDE` to `/tmp/solstice-module-cache` and generates `AppIcon.icns` in pure Swift (no `iconutil` temp-dir dependency).
- Keep Swift 6 strict concurrency warning-free (`swiftLanguageMode(.v6)`).

### Mobile (Flutter + iOS + Android)
```bash
cd mobile
flutter analyze
flutter test

# iOS arm64 release verification (requires Xcode; IPHONEOS_DEPLOYMENT_TARGET >= 15.0)
flutter build ios --no-codesign

# Android APK builds (requires Java 17-21 via JAVA_HOME or flutter config --jdk-dir)
flutter build apk --debug
flutter build apk --release
```

### Android Emulator Live Inspection (with `android` CLI)
```bash
android emulator list
android emulator start <avd-name>
android run --device emulator-5554 --apks mobile/build/app/outputs/flutter-apk/app-debug.apk --activity com.solstice.studio.solstice_mobile.MainActivity
android screen capture --device emulator-5554 --output /tmp/solstice_screen.png
```
Always visually inspect captured PNGs after UI changes.

---

## 6. Regenerating Icons & Cutting a Release

- **macOS icon**: Handled automatically inside `macos/Scripts/build_app.sh` via `macos/Scripts/generate_icon.swift`.
- **iOS & Android icons**: Run `swift mobile/scripts/generate_mobile_icons.swift mobile/` (note: iOS AppIcon PNGs must remain opaque RGB `noneSkipLast`).
- **Release assets**:
  - macOS: `ditto -c -k --sequesterRsrc --keepParent macos/build/Solstice.app Solstice-macOS-vX.Y.Z.zip`
  - Android: `mobile/build/app/outputs/flutter-apk/app-release.apk` → `Solstice-Android-vX.Y.Z.apk`
  - iOS: wrap `mobile/build/ios/iphoneos/Runner.app` inside `Payload/Solstice.app` and zip with `ditto` into `Solstice-iOS-vX.Y.Z-unsigned.ipa`.
