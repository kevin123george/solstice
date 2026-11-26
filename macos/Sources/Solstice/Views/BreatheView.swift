import SwiftUI

struct BreatheView: View {
    @Bindable var vm: SolsticeViewModel

    var body: some View {
        VStack(spacing: 16) {
            // Borderless Editorial Pattern Selector
            HStack(spacing: 28) {
                ForEach(BreathingPattern.allCases) { pattern in
                    let selected = vm.breathingPattern == pattern
                    Button {
                        vm.selectBreathingPattern(pattern)
                    } label: {
                        VStack(spacing: 6) {
                            Text(pattern.title)
                                .font(.system(size: 13, weight: selected ? .medium : .regular))
                                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.45))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [vm.atmosphere.secondaryAccent, vm.atmosphere.accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: selected ? 20 : 0, height: 2)
                                .animation(.spring(response: 0.3, dampingFraction: 0.82), value: selected)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }

            // 12-Petal Sacred-Geometry Iridescent Glass Mandala
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                let state = computeBreathState(now: timeline.date)

                VStack(spacing: 18) {
                    ZStack {
                        // Outer soft breathing aura
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        vm.atmosphere.accent.opacity(0.34),
                                        vm.atmosphere.secondaryAccent.opacity(0.12),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: 145
                                )
                            )
                            .frame(width: 246, height: 246)
                            .scaleEffect(0.68 + state.scale * 0.42)

                        // Gossamer sacred-geometry outer hairline ring
                        Circle()
                            .strokeBorder(vm.atmosphere.secondaryAccent.opacity(0.24), lineWidth: 0.65)
                            .frame(
                                width: CGFloat(152 + state.scale * 92),
                                height: CGFloat(152 + state.scale * 92)
                            )

                        // Outer 6 iridescent petals
                        ZStack {
                            ForEach(0..<6, id: \.self) { i in
                                let angle = Double(i) * 60.0 + state.rotationDegrees
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                vm.atmosphere.accent.opacity(0.26),
                                                vm.atmosphere.secondaryAccent.opacity(0.10)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.75)
                                    )
                                    .frame(width: 112, height: 112)
                                    .offset(y: -CGFloat(12.0 + state.scale * 42.0))
                                    .rotationEffect(.degrees(angle))
                            }
                        }
                        .scaleEffect(0.65 + state.scale * 0.40)

                        // Inner 6 counter-rotating champagne/pearl petals
                        ZStack {
                            ForEach(0..<6, id: \.self) { i in
                                let angle = Double(i) * 60.0 - state.rotationDegrees * 0.7 + 30.0
                                Circle()
                                    .fill(vm.atmosphere.secondaryAccent.opacity(0.14))
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.65)
                                    )
                                    .frame(width: 76, height: 76)
                                    .offset(y: -CGFloat(8.0 + state.scale * 24.0))
                                    .rotationEffect(.degrees(angle))
                            }
                        }
                        .scaleEffect(0.68 + state.scale * 0.36)

                        // Luminous sapphire center core
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color.white.opacity(0.24 + state.scale * 0.16),
                                        vm.atmosphere.accent.opacity(0.12)
                                    ],
                                    center: UnitPoint(x: 0.32, y: 0.32),
                                    startRadius: 0,
                                    endRadius: 50
                                )
                            )
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.40), lineWidth: 0.9)
                            )
                            .frame(width: 82, height: 82)
                            .scaleEffect(0.86 + state.scale * 0.22)

                        if vm.isBreathingActive {
                            Text("\(state.remainingSeconds)")
                                .font(.system(size: 32, weight: .ultraLight))
                                .monospacedDigit()
                                .foregroundStyle(Color.white.opacity(0.96))
                        } else {
                            Image(systemName: "wind")
                                .font(.system(size: 24, weight: .light))
                                .foregroundStyle(Color.white.opacity(0.84))
                        }
                    }
                    .frame(width: 246, height: 246)

                    // Poetic Editorial Serif Prompt
                    VStack(spacing: 5) {
                        Text(vm.isBreathingActive ? state.phaseLabel : "Ready to reset")
                            .font(.system(size: 26, weight: .regular, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.96))
                        Text(
                            vm.isBreathingActive
                                ? "Cycle \(state.cycleNumber) · Harmonic sound swells with your breath"
                                : vm.breathingPattern.subtitle
                        )
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color.white.opacity(0.50))
                    }
                }
            }

            // Sculptural Liquid Glass Start / Stop Button
            Button {
                vm.toggleBreathing()
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: vm.isBreathingActive ? "stop.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(vm.isBreathingActive ? "End Breathing" : "Begin Guided Breath")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(vm.isBreathingActive ? Color.white : Color(red: 0.05, green: 0.07, blue: 0.11))
                .padding(.horizontal, 28)
                .frame(height: 46)
                .background {
                    if vm.isBreathingActive {
                        Capsule()
                            .fill(Color.white.opacity(0.10))
                            .overlay(
                                Capsule()
                                    .strokeBorder(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.32), vm.atmosphere.accent.opacity(0.18)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                    } else {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.94), vm.atmosphere.accent.opacity(0.78)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.9))
                            .shadow(color: vm.atmosphere.accent.opacity(0.34), radius: 20, y: 6)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private struct BreathFrame {
        let scale: Double
        let rotationDegrees: Double
        let phaseLabel: String
        let remainingSeconds: Int
        let cycleNumber: Int
    }

    private func computeBreathState(now: Date) -> BreathFrame {
        guard vm.isBreathingActive else {
            let idle = 0.5 + 0.5 * sin(now.timeIntervalSinceReferenceDate * 0.65)
            return BreathFrame(
                scale: 0.36 + idle * 0.16,
                rotationDegrees: now.timeIntervalSinceReferenceDate * 5.2,
                phaseLabel: "Ready",
                remainingSeconds: 0,
                cycleNumber: 1
            )
        }

        let elapsed = max(0, now.timeIntervalSince(vm.breathingStartDate))
        let cycleDur = vm.breathingPattern.cycleDuration
        let cycleNum = Int(elapsed / cycleDur) + 1
        var inCycle = elapsed.truncatingRemainder(dividingBy: cycleDur)

        let phases = vm.breathingPattern.phases
        var prevTarget = phases.last?.targetScale ?? 0.34

        for phase in phases {
            if inCycle <= phase.duration {
                let u = max(0, min(1, inCycle / phase.duration))
                let eased = 0.5 - 0.5 * cos(u * .pi)
                let scale = prevTarget + (phase.targetScale - prevTarget) * eased
                let rem = max(1, Int(ceil(phase.duration - inCycle)))
                return BreathFrame(
                    scale: scale,
                    rotationDegrees: elapsed * 9.0,
                    phaseLabel: phase.label,
                    remainingSeconds: rem,
                    cycleNumber: cycleNum
                )
            }
            inCycle -= phase.duration
            prevTarget = phase.targetScale
        }

        return BreathFrame(scale: 0.34, rotationDegrees: elapsed * 9.0, phaseLabel: "Exhale", remainingSeconds: 1, cycleNumber: cycleNum)
    }
}
