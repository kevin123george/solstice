# Solstice

**An Atmospheric Focus & Procedural Soundscape Studio for macOS, iOS, and Android** — designed with a unified **Liquid Glass & Swiss Horology** aesthetic and **100% native real-time procedural stereo audio DSP engines** (zero external audio dependencies).

## Highlights

- **5 Living 60/120fps Atmospheres**: *Kyoto Rain*, *Alpine Dawn*, *Midnight Cabin*, *Nordic Coast*, and *Orbital Drift* — complete with volumetric light shafts, lantern bokeh, tapered rain filaments, moonlit fjord waves, rising hearth embers, and dual northern-lights aurora ribbons.
- **Native Real-Time Procedural Stereo Soundscapes**:
  - **macOS & iOS**: Real-time Swift `AVAudioEngine` + `AVAudioSourceNode` (zero audio-thread allocations, background playback on iOS).
  - **Android**: Dedicated high-priority Kotlin `AudioTrack` (`ENCODING_PCM_FLOAT`, 44.1kHz stereo).
  - **7 Live Channels**: *Rain*, *Wind*, *Ocean*, *Hearth*, *Evolving 4-Chord Harmonic Pad*, *Sparse Felt Piano Notes*, and *40Hz Focus Pulse*, routed through an algorithmic **Stereo Hall Reverb** with breath-synced filter modulation and a resonant **Tibetan Singing Bowl** completion chime.
- **Swiss Horology Celestial Astrolabe Dial**: Drag directly around the 60-tick luminous ring (5–90 min) with haptic feedback, orbiting starlight pearls, sapphire glass specular lens, borderless mode strip (*Focus*, *Deep Work*, *Rest*, *Open Flow*), and an editorial intention anchor.
- **Fine-Grained Glass & Opacity Controls (macOS)**: Dial **Crystal · Frosted · Smoked · Deep** presets, continuous **Backdrop Opacity** (`8%`–`100%`), **Atmosphere Glow**, and **Frosted Desktop Blur** (`NSVisualEffectView`) — plus **Zen Auto-Fade**, **Compact Floating Mode** (`⌘⇧F`), **Park a Thought** (`⌘K`), and a rich **Menu Bar Popover**.
- **Guided Breathwork Sanctuary**: 12-petal sacred-geometry iridescent glass mandala (*Calm 4·7·8*, *Box 4·4·4·4*, *Resonant 5·5*) synchronized with the harmonic audio filter swell.
- **Focus Rhythm & 12-Week Consistency Heatmap**: Local offline persistence for sessions, daily streaks, 7-day capsule charts, 12-week consistency heatmaps, saved custom sound blends, and parked thoughts.

## Repository Structure

```text
solstice/
├── macos/     # Native Swift 6 + SwiftUI + AppKit + AVAudioEngine macOS app
└── mobile/    # Flutter UI + native Swift (iOS) & Kotlin (Android) real-time DSP engines
```

## Quick Start

### macOS
```bash
cd macos
./Scripts/build_app.sh
open build/Solstice.app
```

### iOS & Android
```bash
cd mobile
flutter run -d ios      # or open ios/Runner.xcworkspace in Xcode
flutter run -d android  # or flutter build apk --release
```

## License

MIT
