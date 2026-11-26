import SwiftUI

struct CompactFloatView: View {
    @Bindable var vm: SolsticeViewModel

    var body: some View {
        HStack(spacing: 14) {
            // Mini luminous progress ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.14), lineWidth: 3.5)
                Circle()
                    .trim(from: 0, to: max(0.03, vm.progress))
                    .stroke(
                        vm.atmosphere.accent,
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: vm.atmosphere.accent.opacity(0.8), radius: 5)

                Image(systemName: vm.atmosphere.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(vm.atmosphere.accent)
            }
            .frame(width: 42, height: 42)

            // Time & Intention
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.displayTimeString)
                    .font(.system(size: 24, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.white)
                    .contentTransition(.numericText())

                Text(vm.intention.isEmpty ? vm.atmosphere.name : vm.intention)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            // Mini controls
            HStack(spacing: 8) {
                Button {
                    vm.toggleTimer()
                } label: {
                    Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.88))
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.92))
                        )
                }
                .buttonStyle(.plain)
                .help("Start / Pause")

                Button {
                    vm.toggleSound()
                } label: {
                    Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.45))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help("Mute / Unmute Soundscape")

                Button {
                    vm.toggleCompactMode()
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.72))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help("Expand Full Studio")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .padding(.top, 10) // Clear traffic light insets gracefully
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
