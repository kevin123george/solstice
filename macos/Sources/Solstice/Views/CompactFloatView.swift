import SwiftUI

struct CompactFloatView: View {
    @Bindable var vm: SolsticeViewModel

    var body: some View {
        HStack(spacing: 14) {
            // Mini Horological Luminous Ring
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
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(vm.atmosphere.accent)
            }
            .frame(width: 42, height: 42)

            // Horological Time + Editorial Serif Intention
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.displayTimeString)
                    .font(.system(size: 24, weight: .ultraLight))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.96))
                    .contentTransition(.numericText())

                Text(vm.intention.isEmpty ? vm.atmosphere.name : vm.intention)
                    .font(.system(size: 12, design: .serif))
                    .italic()
                    .foregroundStyle(Color.white.opacity(0.58))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            // Mini Liquid Glass Controls
            HStack(spacing: 8) {
                Button {
                    vm.toggleTimer()
                } label: {
                    Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color(red: 0.05, green: 0.07, blue: 0.11))
                        .frame(width: 31, height: 31)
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
                    vm.toggleSound()
                } label: {
                    Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.42))
                        .frame(width: 29, height: 29)
                        .liquidGlass(in: Circle(), tint: vm.atmosphere.accent, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help("Mute / Unmute Soundscape (⌘M)")

                Button {
                    vm.exitCompactMode()
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.76))
                        .frame(width: 29, height: 29)
                        .liquidGlass(in: Circle(), tint: .white, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help("Expand Full Studio (⌘⇧F)")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            vm.exitCompactMode()
        }
    }
}
