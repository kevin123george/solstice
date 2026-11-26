# Solstice 2.0

**An Atmospheric Focus & Procedural Soundscape Studio for macOS** — built natively in Swift 6, SwiftUI, AppKit, and `AVAudioEngine` with zero external dependencies.

## Features

- **5 Living 60fps Atmospheres + Cursor Light Bloom**: *Kyoto Rain*, *Alpine Dawn*, *Midnight Cabin*, *Nordic Coast*, and *Orbital Drift* — with optional **Translucent Desktop Glass** (`⌘G`) vibrancy and **Zen Auto-Fade** (`⌘⇧Z`) that dims all UI chrome while you're in flow.
- **Studio Procedural Soundscape Engine**: 7 stereo-synthesized channels (*Rain*, *Wind*, *Ocean*, *Hearth*, *Evolving 4-Chord Harmonic Pad*, *Sparse Felt Piano Notes*, and *40Hz Focus Pulse*) routed through an algorithmic **Stereo Hall Reverb** with breath-synced filter modulation, a resonant singing bowl chime, and **Saved Custom Mix Presets** persisted locally.
- **Tactile Radial Focus Dial & "Park a Thought" (`⌘K`)**: Drag directly around the 60-tick luminous ring (5–90 min) with haptic clicks, anchor each block with an intention, dump distractions in 1 second via `⌘K`, and get macOS completion notifications + one-click Rest breaks.
- **Guided Breathwork Sanctuary**: Translucent 6-petal glass lotus (*Calm 4·7·8*, *Box 4·4·4·4*, *Resonant 5·5*) synchronized with the harmonic audio filter swell.
- **Focus Rhythm & 12-Week Consistency Heatmap**: Local persistence in `~/Library/Application Support/Solstice/` with a 7-day capsule chart, 12-week heatmap, streak tracking, completed intentions, and parked thoughts review.
- **Rich Glass Menu Bar Mini-Studio**: Click the macOS menu bar icon for a dark-glass popover with live timer ring, atmosphere dots, volume control, and quick thought capture — plus always-on-top **Compact Floating Mode** (`⌘⇧F`).

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘P` | Start / Pause focus timer |
| `⌘R` | Reset timer |
| `⌘K` | Park a Thought quick capture |
| `⌘M` | Mute / Unmute soundscape |
| `⌘⇧B` | Ring singing bowl chime |
| `⌘G` | Toggle Translucent Desktop Glass |
| `⌘⇧Z` | Toggle Zen Auto-Fade |
| `⌘⇧F` | Toggle Compact Floating Mode |
| `⌘1` – `⌘4` | Switch tabs (Focus / Soundscape / Breathe / Rhythm) |
| `⌘⌥1` – `⌘⌥5` | Switch atmosphere |

## Building & Running

```bash
./Scripts/build_app.sh
open build/Solstice.app
```
