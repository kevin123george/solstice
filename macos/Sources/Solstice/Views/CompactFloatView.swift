import SwiftUI

struct CompactFloatView: View {
    @Bindable var vm: SolsticeViewModel

    var body: some View {
        VStack(spacing: 7) {
            // Subtle Top Row: Keeps top-left macOS traffic lights clear, whispers Time & Weather on top-right
            HStack {
                Spacer(minLength: 64)

                if vm.showAmbientClock || (vm.weatherEnabled && vm.weatherSnapshot != nil) {
                    TimelineView(.periodic(from: .now, by: 15)) { context in
                        HStack(spacing: 5) {
                            if vm.showAmbientClock {
                                Text(context.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                                    .font(.system(size: 10.5, weight: .light))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.white.opacity(0.48))
                            }

                            if vm.weatherEnabled, let weather = vm.weatherSnapshot {
                                if vm.showAmbientClock {
                                    Text("·")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Color.white.opacity(0.28))
                                }
                                Button {
                                    vm.refreshWeather()
                                } label: {
                                    HStack(spacing: 3.5) {
                                        Image(systemName: weather.sfSymbol)
                                            .font(.system(size: 10, weight: .regular))
                                            .foregroundStyle(vm.atmosphere.accent.opacity(0.78))
                                        Text(weather.formattedTemperature(useFahrenheit: vm.weatherUseFahrenheit))
                                            .font(.system(size: 10.5, weight: .light))
                                            .monospacedDigit()
                                            .foregroundStyle(Color.white.opacity(0.52))
                                    }
                                }
                                .buttonStyle(.plain)
                                .help("\(weather.conditionLabel) · \(weather.cityName) — Click to refresh")
                            }
                        }
                        .lineLimit(1)
                    }
                }
            }
            .frame(height: 14)

            // Middle Row: Horological Ring + Timer/Intention + Play/Expand Orbs
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 2.6)
                    Circle()
                        .trim(from: 0, to: max(0.03, vm.progress))
                        .stroke(
                            LinearGradient(
                                colors: [vm.atmosphere.secondaryAccent, vm.atmosphere.accent, Color.white],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 2.8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: vm.atmosphere.accent.opacity(0.8), radius: 5)

                    Image(systemName: vm.atmosphere.icon)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(vm.atmosphere.accent)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(vm.displayTimeString)
                        .font(.system(size: 23, weight: .ultraLight))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.96))
                        .contentTransition(.numericText())

                    Text(vm.intention.isEmpty ? vm.atmosphere.name : vm.intention)
                        .font(.system(size: 11.5, design: .serif))
                        .italic()
                        .foregroundStyle(Color.white.opacity(0.56))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                HStack(spacing: 7) {
                    Button {
                        vm.toggleTimer()
                    } label: {
                        Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(red: 0.05, green: 0.07, blue: 0.11))
                            .frame(width: 30, height: 30)
                            .background(
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white, vm.atmosphere.accent.opacity(0.84)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Start / Pause (⌘P)")

                    Button {
                        vm.exitCompactMode()
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.76))
                            .frame(width: 28, height: 28)
                            .liquidGlass(in: Circle(), tint: .white, fillOpacity: 0.14)
                    }
                    .buttonStyle(.plain)
                    .help("Expand Full Studio (⌘⇧F)")
                }
            }

            // Bottom Row: Inline Liquid Glass Soundscape Volume Scrubber
            HStack(spacing: 8) {
                Button {
                    vm.toggleSound()
                } label: {
                    Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.40))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
                .help("Mute / Unmute Soundscape (⌘M)")

                LiquidGlassVolumeScrubber(
                    value: vm.masterVolume,
                    isMuted: !vm.isSoundPlaying,
                    accent: vm.atmosphere.accent,
                    onChange: { vm.setMasterVolume($0) }
                )

                Text("\(Int(((vm.isSoundPlaying ? vm.masterVolume : 0) * 100).rounded()))%")
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.48))
                    .frame(width: 28, alignment: .trailing)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 2)
            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.12, specularStrength: 0.7)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            vm.exitCompactMode()
        }
    }
}
