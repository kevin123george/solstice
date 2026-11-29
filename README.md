<p align="center">
  <img src="docs/icon.png" alt="Solstice App Icon" width="112" />
</p>

<h1 align="center">Solstice — by Atelier Astra</h1>

<p align="center">
  <strong>An Atmospheric Focus &amp; Real-Time Procedural Soundscape Studio for macOS, iOS, and Android.</strong><br />
  <em>Calm things, carefully made.</em>
</p>

<p align="center">
  <a href="https://github.com/kevin123george/solstice/releases/tag/v2.0.0"><img src="https://img.shields.io/badge/Release-v2.0.0-8FCCF5?style=flat-square" alt="Release v2.0.0" /></a>
  <img src="https://img.shields.io/badge/Platforms-macOS%20%7C%20iOS%20%7C%20Android-F5BD70?style=flat-square" alt="Platforms" />
  <img src="https://img.shields.io/badge/Audio-100%25%20Native%20Procedural%20DSP-73E0D1?style=flat-square" alt="Native Procedural DSP" />
  <img src="https://img.shields.io/badge/License-MIT-AD99FF?style=flat-square" alt="MIT License" />
</p>

Solstice pairs a **Liquid Glass & Swiss Horology** interface with real-time procedural stereo sound synthesis rendered natively on every platform — zero MP3 packs, zero accounts, and 100% offline.

---

## Screenshots

### macOS Studio (Native Swift 6 · SwiftUI · AppKit · AVAudioEngine)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/macos-focus.png" alt="Solstice macOS Focus — Orbital Drift" />
      <br /><sub><strong>Focus Studio</strong> — Celestial Astrolabe Dial (<em>Orbital Drift</em>)</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/macos-soundscape.png" alt="Solstice macOS Soundscape — Kyoto Rain" />
      <br /><sub><strong>Procedural Soundscape</strong> — 7 Crystal-Tube Faders (<em>Kyoto Rain</em>)</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/macos-breathe.png" alt="Solstice macOS Breathe — Alpine Dawn" />
      <br /><sub><strong>Breathwork Sanctuary</strong> — 12-Petal Glass Mandala (<em>Alpine Dawn</em>)</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/macos-rhythm.png" alt="Solstice macOS Rhythm — Midnight Cabin" />
      <br /><sub><strong>Focus Rhythm</strong> — 7-Day Chart &amp; 12-Week Heatmap (<em>Midnight Cabin</em>)</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="docs/screenshots/macos-settings.png" alt="Solstice macOS Studio Preferences — Interactive Anchor Mini-Map" width="76%" />
      <br /><sub><strong>Studio Preferences (⌘,)</strong> — Glass Translucency, Interactive 6-Point Screen Anchor Map &amp; Float Controls</sub>
    </td>
  </tr>
</table>

### iOS & Android (Flutter 60/120fps · Native Swift & Kotlin Stereo DSP)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/mobile-focus.png" alt="Solstice Mobile Focus" width="260" />
      <br /><sub><strong>Focus</strong> — Tactile Radial Dial</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/mobile-soundscape.png" alt="Solstice Mobile Soundscape" width="260" />
      <br /><sub><strong>Soundscape</strong> — Native Stereo DSP</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/mobile-breathe.png" alt="Solstice Mobile Breathe" width="260" />
      <br /><sub><strong>Breathe</strong> — Breath-Synced Audio</sub>
    </td>
  </tr>
</table>

---

## Downloads (`v2.0.0`)

Pre-built binaries are published on the [v2.0.0 Release page](https://github.com/kevin123george/solstice/releases/tag/v2.0.0):

| Platform | Asset | Notes |
| --- | --- | --- |
| **macOS** (Apple Silicon, macOS 14+) | `Solstice-macOS-v2.0.0.zip` | Unzip and open `Solstice.app` (ad-hoc signed; right-click → Open on first launch if prompted) |
| **Android** (Universal APK) | `Solstice-Android-v2.0.0.apk` | Production release APK ready to sideload |
| **iOS** (iOS 15+ arm64) | `Solstice-iOS-v2.0.0-unsigned.ipa` | Unsigned release `.ipa` for AltStore / SideStore / Xcode signing |

---

## Features

### 5 Living 60/120fps Atmospheres
Each atmosphere blends a painterly procedural backdrop (with volumetric crepuscular light rays and fine luminance grain) with its own 4-chord evolving ambient progression and pentatonic felt-piano scale:

- **Kyoto Rain** — Slate glass, warm distant lantern bokeh, tapered rain filaments, and concentric water ripples (*Dm9 → Bbmaj7 → Gm9 → Asus4*)
- **Alpine Dawn** — Rose-gold alpenglow horizon and sunlit floating dust motes (*Fmaj9 → Dm11 → Bbmaj9 → C6/9*)
- **Midnight Cabin** — Smoked cedar warmth, flickering hearth glow, and buoyant embers (*Cmaj9 → Am9 → Fmaj7 → G6*)
- **Nordic Coast** — Layered fjord sine-wave swells with moonlit crest hairlines (*Em11 → Cmaj9 → Gmaj9 → Dsus2*)
- **Orbital Drift** — Twinkling starfield and dual northern-lights aurora ribbons (*Aadd9 → F#m11 → Dmaj9 → E6sus4*)

### Procedural Stereo Audio Engine
Synthesized live in real time on the native audio render thread with **zero third-party audio libraries**:
- **7 Independent Channels**: *Rain* (pink noise + glass droplets), *Wind* (sweeping stereo resonant bandpass gusts), *Ocean* (dual-LFO tidal surf), *Hearth* (low warm rumble + stochastic cedar crackles), *Evolving 4-Chord Harmonic Pad* (stereo-detuned 4-voice chord drifting every 18s), *Felt Notes* (sparse soft-hammer pentatonic piano notes), and *Focus Pulse* (subtle 40Hz clarity modulation).
- **Algorithmic Stereo Hall Reverb**: Pre-allocated 6-comb + 3-allpass stereo Freeverb bus feeding droplets, harmonic pad, felt notes, and the singing bowl.
- **Tibetan Singing Bowl Chime**: Synthesized multi-partial resonant bell chord for session completions and previews.
- **Breath-Synced Audio**: In **Breathe** mode, the harmonic pad filter opens and softens smoothly in lockstep with your inhale/exhale cycle.
- **Saved Custom Mix Presets**: Sculpt any combination of channels with crystal-tube vertical faders and save named presets for one-tap recall.

### Focus Studio & Native Polish
- **Swiss Horology Celestial Astrolabe Dial**: Drag directly around the 60-tick luminous ring to sculpt durations (5–90 min) with tactile haptics, orbiting starlight pearls, sapphire crystal reflection, and an editorial intention anchor.
- **Park a Thought (`⌘K` on macOS / inbox orb on mobile)**: Dump intrusive thoughts in 1 second without breaking flow, then check them off on your break.
- **Guided Breathwork Sanctuary**: 12-petal counter-rotating sacred-geometry glass mandala supporting *Calm 4·7·8*, *Box 4·4·4·4*, and *Resonant 5·5*.
- **Focus Rhythm & Insights**: Daily totals, streaks, 7-day capsule bar chart, 12-week consistency heatmap, completed intentions, and parked thoughts review.
- **Studio Preferences (`⌘,` on macOS / gear orb on mobile)**: Configure **Ambient Clock & Weather** (whisper-quiet local clock + opt-in keyless Open-Meteo live weather with auto-location or manual city override, `°C`/`°F`, and optional **Sync Atmosphere to Weather**), acoustics, and local data.
- **macOS Exclusives**:
  - **Interactive 6-Point Screen Anchor Mini-Map**: Inside **Studio Preferences (`⌘,`)**, click any of 6 screen anchors (Top/Bottom × Left/Center/Right), tune **Edge Margin** (`12pt–80pt`) with live visual preview, **Idle Delay**, **Only While Timer Is Running**, **Always on Top**, **All Spaces**, and **Preview Float**.
  - **Fine-Grained Glass & Opacity Controls**: One-click **Crystal / Frosted / Smoked / Deep** presets, continuous **Backdrop Opacity** (`8%`–`100%`), **Atmosphere Glow** slider, and native behind-window **Frosted Desktop Blur** (`NSVisualEffectView`).
  - **Zen Auto-Fade (`⌘⇧Z`)**: Fades away all chrome after ~4s of cursor stillness while in focus.
  - **Auto-Compact Floating Mode (`⌘⇧F`)**: Automatically shrinks into an always-on-top mini-player pill anchored to your chosen corner (bottom-right by default with customizable margin) when idle.
  - **Rich Menu Bar Popover**: Live countdown ring, 5-pearl atmosphere switcher, volume slider, translucent glass toggle, and inline thought capture.

---

## Architecture

```text
solstice/
├── AGENTS.md                       # AI agent & contributor engineering guide
├── README.md
├── LICENSE
├── docs/
│   ├── icon.png
│   └── screenshots/                # Live Retina macOS & mobile screenshots
├── macos/                          # Native macOS app (Swift 6, SwiftUI, AppKit, AVAudioEngine)
│   ├── Package.swift
│   ├── Scripts/
│   │   ├── build_app.sh            # Builds Release binary, generates AppIcon.icns, codesigns .app
│   │   └── generate_icon.swift     # Pure CoreGraphics Retina .icns generator
│   └── Sources/Solstice/
│       ├── SolsticeApp.swift       # WindowGroup, MenuBarExtra popover, keyboard shortcuts
│       ├── Audio/SoundscapeEngine.swift
│       ├── Models/{Atmosphere,SessionModels}.swift
│       ├── State/SolsticeViewModel.swift
│       └── Views/                  # LiquidGlassStyle, AtmosphericCanvas, Focus, Mixer, Breathe, Rhythm, Float, Popover
└── mobile/                         # iOS & Android app (Flutter UI + Native Swift & Kotlin DSP)
    ├── pubspec.yaml
    ├── lib/                        # Shared Flutter 60/120fps Liquid Glass UI & MethodChannel bridge
    ├── ios/Runner/AppDelegate.swift    # Native iOS AVAudioEngine DSP (background playback enabled)
    ├── android/app/src/main/kotlin/com/solstice/studio/solstice_mobile/
    │   ├── MainActivity.kt         # Flutter MethodChannel registration
    │   └── SolsticeAudioEngine.kt  # Native Android AudioTrack stereo float PCM DSP
    └── scripts/generate_mobile_icons.swift
```

---

## Building from Source

### macOS (Xcode 16+ / Swift 6, macOS 14+)
```bash
cd macos
./Scripts/build_app.sh
open build/Solstice.app
```

### iOS (Flutter 3.x + Xcode)
```bash
cd mobile
flutter pub get
flutter analyze && flutter test
flutter build ios --no-codesign
# Open in Xcode to sign and deploy to an iPhone/iPad:
open ios/Runner.xcworkspace
```

### Android (Flutter 3.x + JDK 17–21 + Android SDK)
```bash
cd mobile
flutter pub get
flutter build apk --release
# Or run directly on a connected device/emulator:
flutter run -d android
```

---

## macOS Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘P` | Begin / Pause focus timer |
| `⌘R` | Reset timer |
| `⌘K` | Park a Thought quick capture |
| `⌘M` | Mute / Unmute soundscape |
| `⌘⇧B` | Ring Tibetan singing bowl |
| `⌘G` | Toggle Translucent Desktop Glass |
| `⌘[` / `⌘]` | Decrease / Increase backdrop opacity (`10%` steps) |
| `⌘⇧Z` | Toggle Zen Auto-Fade |
| `⌘⇧F` | Toggle Compact Floating Mode |
| `⌘,` | Open / Close Studio Preferences |
| `⌘1` – `⌘4` | Switch tabs (Focus / Soundscape / Breathe / Rhythm) |
| `⌘⌥1` – `⌘⌥5` | Switch atmosphere |

---

## Privacy & Offline-First

Solstice collects **zero analytics or telemetry** and makes **zero network requests by default**. Enabling optional **Live Weather** in Studio Preferences fetches current conditions from keyless [Open-Meteo](https://open-meteo.com/) (plus optional city-level auto-detection via GeoJS when no manual city is entered). All sessions, custom mixes, preferences, and parked thoughts are stored strictly locally:
- **macOS / iOS**: `Application Support/Solstice/{sessions,preferences}.json`
- **Android**: `context.filesDir/Solstice/{sessions,preferences}.json`

## License

Released under the [MIT License](LICENSE).
