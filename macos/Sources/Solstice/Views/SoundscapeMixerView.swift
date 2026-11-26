import SwiftUI

struct SoundscapeMixerView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var isSavingPreset = false
    @State private var newPresetName = ""
    @FocusState private var isPresetNameFocused: Bool

    var body: some View {
        VStack(spacing: 18) {
            // Editorial Header & Master Controls
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Procedural Soundscape")
                        .font(.system(size: 20, weight: .regular, design: .serif))
                        .foregroundStyle(Color.white)
                    Text("Stereo hall reverb · Evolving 4-chord harmony · Felt piano notes")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.white.opacity(0.50))
                }

                Spacer()

                HStack(spacing: 10) {
                    Button {
                        vm.toggleSound()
                    } label: {
                        Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.42))
                    }
                    .buttonStyle(.plain)
                    .help("Mute / Unmute Soundscape (⌘M)")

                    Slider(
                        value: Binding(
                            get: { vm.masterVolume },
                            set: { vm.setMasterVolume($0) }
                        ),
                        in: 0...1
                    )
                    .tint(vm.atmosphere.accent)
                    .frame(width: 104)

                    Text("\(Int(vm.masterVolume * 100))%")
                        .font(.system(size: 11.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.62))
                        .frame(width: 34, alignment: .trailing)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.14)

                Button {
                    vm.resetMixToAtmosphere()
                } label: {
                    Text("Reset")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(vm.atmosphere.accent.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            // 7 Sculptural Crystal-Tube Glass Faders
            HStack(spacing: 14) {
                ForEach(Array(SoundChannel.allCases.enumerated()), id: \.element.id) { index, channel in
                    let val = vm.value(for: channel)
                    let meter = vm.channelLevels.indices.contains(index) ? vm.channelLevels[index] : 0.0
                    CrystalTubeFader(
                        channel: channel,
                        value: val,
                        meterLevel: vm.isSoundPlaying ? meter : 0,
                        accent: vm.atmosphere.accent,
                        secondaryAccent: vm.atmosphere.secondaryAccent
                    ) { newVal in
                        vm.setValue(newVal, for: channel)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Divider()
                .overlay(Color.white.opacity(0.08))

            // Saved Custom Mix Presets + Singing Bowl Preview
            HStack(spacing: 10) {
                if isSavingPreset {
                    HStack(spacing: 8) {
                        TextField("Preset name (e.g. Late Rain)…", text: $newPresetName)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white)
                            .frame(width: 175)
                            .focused($isPresetNameFocused)
                            .onSubmit { savePreset() }

                        Button("Save") {
                            savePreset()
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(vm.atmosphere.accent))
                        .buttonStyle(.plain)

                        Button {
                            isSavingPreset = false
                            newPresetName = ""
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.2)
                } else {
                    Button {
                        isSavingPreset = true
                        isPresetNameFocused = true
                    } label: {
                        Label("Save Mix", systemImage: "plus")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(vm.atmosphere.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(vm.atmosphere.accent.opacity(0.14))
                                    .overlay(Capsule().strokeBorder(vm.atmosphere.accent.opacity(0.35), lineWidth: 0.8))
                            )
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        if vm.savedMixPresets.isEmpty {
                            Text("Sculpt any blend above and save it for one-click recall.")
                                .font(.system(size: 12, design: .serif))
                                .italic()
                                .foregroundStyle(Color.white.opacity(0.42))
                        } else {
                            ForEach(vm.savedMixPresets) { saved in
                                let atm = Atmosphere.forID(saved.atmosphereID)
                                HStack(spacing: 6) {
                                    Button {
                                        vm.applySavedMixPreset(saved)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(atm.accent)
                                                .frame(width: 6.5, height: 6.5)
                                                .shadow(color: atm.accent, radius: 4)
                                            Text(saved.name)
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundStyle(Color.white.opacity(0.88))
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        vm.deleteSavedMixPreset(saved.id)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundStyle(Color.white.opacity(0.38))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5.5)
                                .liquidGlass(in: Capsule(), tint: atm.accent, fillOpacity: 0.14)
                            }
                        }
                    }
                }

                Spacer(minLength: 8)

                Button {
                    vm.previewChime()
                } label: {
                    Label("Singing Bowl", systemImage: "bell")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.78))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .liquidGlass(in: Capsule(), tint: vm.atmosphere.secondaryAccent, fillOpacity: 0.12)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(maxWidth: 830)
        .liquidGlass(in: RoundedRectangle(cornerRadius: 28, style: .continuous), tint: vm.atmosphere.accent, fillOpacity: 0.24)
    }

    private func savePreset() {
        let trimmed = newPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        vm.saveCurrentMixPreset(name: trimmed)
        newPresetName = ""
        isSavingPreset = false
    }
}

private struct CrystalTubeFader: View {
    let channel: SoundChannel
    let value: Double
    let meterLevel: Double
    let accent: Color
    let secondaryAccent: Color
    let onChange: (Double) -> Void

    @State private var isHovering = false
    private let trackHeight: CGFloat = 190

    var body: some View {
        VStack(spacing: 10) {
            Text("\(Int((value * 100).rounded()))%")
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(value > 0.01 ? Color.white.opacity(0.90) : Color.white.opacity(0.34))

            GeometryReader { geo in
                let h = geo.size.height
                let fillH = max(0, min(h, h * CGFloat(value)))

                ZStack(alignment: .bottom) {
                    // Crystal glass cylinder well
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isHovering ? 0.11 : 0.08),
                                    Color.black.opacity(0.18),
                                    Color.white.opacity(0.05)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(isHovering ? 0.24 : 0.12), lineWidth: 0.85)
                        )

                    // Fine calibration ticks inside tube
                    VStack {
                        ForEach(0..<5, id: \.self) { _ in
                            Spacer()
                            Rectangle()
                                .fill(Color.white.opacity(0.10))
                                .frame(width: 12, height: 0.7)
                        }
                        Spacer()
                    }

                    // Molten luminous liquid fill
                    Capsule()
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: Color.white.opacity(0.92), location: 0.0),
                                    .init(color: accent.opacity(0.84), location: 0.25),
                                    .init(color: secondaryAccent.opacity(0.54), location: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: fillH)
                        .shadow(color: accent.opacity(value > 0.05 ? 0.36 : 0.0), radius: 10)

                    // Live acoustic pulse shimmer
                    if meterLevel > 0.01 && value > 0.02 {
                        Capsule()
                            .fill(Color.white.opacity(0.18 * min(1.0, meterLevel * 2.1)))
                            .frame(height: max(8, fillH * CGFloat(min(1.0, 0.35 + meterLevel))))
                            .animation(.easeOut(duration: 0.1), value: meterLevel)
                    }

                    // Specular left-edge glass gleam
                    HStack {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.28), Color.white.opacity(0.03)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 2.2)
                            .padding(.vertical, 12)
                            .padding(.leading, 7)
                        Spacer()
                    }
                }
                .clipShape(Capsule())
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let ratio = 1.0 - (drag.location.y / h)
                            onChange(Double(max(0, min(1, ratio))))
                        }
                )
            }
            .frame(width: 48, height: trackHeight)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.16)) {
                    isHovering = hovering
                }
            }

            VStack(spacing: 2.5) {
                Image(systemName: channel.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(value > 0.01 ? accent : Color.white.opacity(0.40))

                Text(channel.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(value > 0.01 ? 0.92 : 0.56))
                    .lineLimit(1)

                Text(channel.subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(Color.white.opacity(0.42))
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
