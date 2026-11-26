import AppKit
import SwiftUI

/// Rich dark Liquid Glass mini-studio popover inside the macOS Menu Bar Extra.
struct MenuBarPopoverView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var quickThought = ""

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    vm.atmosphere.baseTop,
                    vm.atmosphere.baseMid.opacity(0.96),
                    vm.atmosphere.baseBottom
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 14) {
                // Header: Mini Horological Ring + Time + Transport
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.10), lineWidth: 2.8)
                        Circle()
                            .trim(from: 0, to: max(0.03, vm.progress))
                            .stroke(
                                LinearGradient(
                                    colors: [vm.atmosphere.secondaryAccent, vm.atmosphere.accent, Color.white],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: vm.atmosphere.accent.opacity(0.8), radius: 5)
                        Image(systemName: vm.atmosphere.icon)
                            .font(.system(size: 12.5))
                            .foregroundStyle(vm.atmosphere.accent)
                    }
                    .frame(width: 44, height: 44)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.displayTimeString)
                            .font(.system(size: 25, weight: .ultraLight))
                            .monospacedDigit()
                            .foregroundStyle(Color.white)
                            .contentTransition(.numericText())
                        Text(vm.intention.isEmpty ? "\(vm.atmosphere.name) · \(vm.preset.title)" : vm.intention)
                            .font(.system(size: 12, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.56))
                            .lineLimit(1)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Button {
                            vm.toggleTimer()
                        } label: {
                            Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color(red: 0.05, green: 0.07, blue: 0.11))
                                .frame(width: 32, height: 32)
                                .background(
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white, vm.atmosphere.accent.opacity(0.82)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            vm.resetTimer()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.72))
                                .frame(width: 28, height: 28)
                                .liquidGlass(in: Circle(), tint: vm.atmosphere.accent, fillOpacity: 0.14)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Atmosphere 5-Pearl Quick Selector
                HStack(spacing: 6) {
                    ForEach(Atmosphere.all) { atm in
                        let selected = vm.atmosphereID == atm.id
                        Button {
                            vm.selectAtmosphere(atm.id)
                        } label: {
                            VStack(spacing: 4) {
                                Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [Color.white, atm.accent, atm.secondaryAccent],
                                            center: UnitPoint(x: 0.3, y: 0.3),
                                            startRadius: 0,
                                            endRadius: 8
                                        )
                                    )
                                    .frame(width: 13, height: 13)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(selected ? 0.9 : 0), lineWidth: 1.2)
                                    )
                                    .shadow(color: atm.accent.opacity(selected ? 0.9 : 0.25), radius: selected ? 6 : 2)
                                Text(shortName(for: atm))
                                    .font(.system(size: 10, design: .serif))
                                    .foregroundStyle(selected ? Color.white : Color.white.opacity(0.48))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(selected ? atm.accent.opacity(0.16) : Color.white.opacity(0.03))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Master Soundscape Volume + Mute + Chime
                HStack(spacing: 10) {
                    Button {
                        vm.toggleSound()
                    } label: {
                        Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: 12.5))
                            .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.42))
                    }
                    .buttonStyle(.plain)

                    Slider(
                        value: Binding(
                            get: { vm.masterVolume },
                            set: { vm.setMasterVolume($0) }
                        ),
                        in: 0...1
                    )
                    .tint(vm.atmosphere.accent)

                    Button {
                        vm.previewChime()
                    } label: {
                        Image(systemName: "bell")
                            .font(.system(size: 12))
                            .foregroundStyle(vm.atmosphere.secondaryAccent.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .help("Ring Singing Bowl")
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 13, style: .continuous), tint: vm.atmosphere.accent, fillOpacity: 0.14)

                // Compact Window Glass Opacity Slider
                HStack(spacing: 10) {
                    Button {
                        vm.isTranslucentGlass.toggle()
                    } label: {
                        Image(systemName: vm.isTranslucentGlass ? "square.on.square.intersection.dashed" : "square.on.square")
                            .font(.system(size: 12))
                            .foregroundStyle(vm.isTranslucentGlass ? vm.atmosphere.accent : Color.white.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Translucent Glass")

                    Slider(
                        value: Binding(
                            get: { vm.isTranslucentGlass ? vm.backdropOpacity : 1.0 },
                            set: { vm.setBackdropOpacity($0) }
                        ),
                        in: 0.08...1.0
                    )
                    .tint(vm.atmosphere.accent)

                    Text("\(Int(((vm.isTranslucentGlass ? vm.backdropOpacity : 1.0) * 100).rounded()))%")
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.55))
                        .frame(width: 30, alignment: .trailing)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 12, style: .continuous), tint: .white, fillOpacity: 0.12)

                // Quick Park a Thought Input
                HStack(spacing: 8) {
                    Image(systemName: "tray.and.arrow.down")
                        .font(.system(size: 11))
                        .foregroundStyle(vm.atmosphere.accent.opacity(0.85))
                    TextField("Park a thought…", text: $quickThought)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5, design: .serif))
                        .foregroundStyle(Color.white)
                        .onSubmit {
                            let trimmed = quickThought.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            vm.addParkedThought(trimmed)
                            quickThought = ""
                        }
                    if !vm.unresolvedThoughts.isEmpty {
                        Text("\(vm.unresolvedThoughts.count)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(vm.atmosphere.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(vm.atmosphere.accent.opacity(0.18)))
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 12, style: .continuous), tint: .white, fillOpacity: 0.12)

                Divider()
                    .overlay(Color.white.opacity(0.08))

                // Footer Window Actions
                HStack(spacing: 8) {
                    Button {
                        vm.showMainWindow()
                    } label: {
                        Label("Open Studio", systemImage: "macwindow")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.88))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.16)
                    }
                    .buttonStyle(.plain)

                    Button {
                        vm.toggleCompactMode()
                        vm.showMainWindow()
                    } label: {
                        Label(vm.isCompactFloatMode ? "Expand" : "Float", systemImage: "pip.enter")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.80))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .liquidGlass(in: Capsule(), tint: .white, fillOpacity: 0.12)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        NSApp.terminate(nil)
                    } label: {
                        Text("Quit")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.50))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .frame(width: 316)
        .preferredColorScheme(.dark)
    }

    private func shortName(for atm: Atmosphere) -> String {
        switch atm.id {
        case .kyotoRain: "Kyoto"
        case .alpineDawn: "Alpine"
        case .midnightCabin: "Cabin"
        case .nordicCoast: "Nordic"
        case .orbitalDrift: "Orbital"
        }
    }
}
