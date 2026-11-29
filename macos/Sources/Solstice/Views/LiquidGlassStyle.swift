import SwiftUI

/// Directional top-lit Liquid Glass surface matching the Solstice Horology design system.
struct LiquidGlassCard<S: InsettableShape>: ViewModifier {
    let shape: S
    let tint: Color
    let fillOpacity: Double
    let specularStrength: Double

    func body(content: Content) -> some View {
        content
            .background(
                shape
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(fillOpacity * 0.45),
                                Color.black.opacity(fillOpacity)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        shape
                            .strokeBorder(
                                LinearGradient(
                                    stops: [
                                        .init(color: Color.white.opacity(0.28 * specularStrength), location: 0.0),
                                        .init(color: tint.opacity(0.12 * specularStrength), location: 0.34),
                                        .init(color: Color.white.opacity(0.03 * specularStrength), location: 0.72),
                                        .init(color: tint.opacity(0.15 * specularStrength), location: 1.0)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.95
                            )
                    )
            )
    }
}

extension View {
    func liquidGlass<S: InsettableShape>(
        in shape: S,
        tint: Color = .white,
        fillOpacity: Double = 0.24,
        specularStrength: Double = 1.0
    ) -> some View {
        modifier(
            LiquidGlassCard(
                shape: shape,
                tint: tint,
                fillOpacity: fillOpacity,
                specularStrength: specularStrength
            )
        )
    }
}

/// Silky click-and-drag Liquid Glass micro-volume scrubber shared by Full Studio and Compact Float.
struct LiquidGlassVolumeScrubber: View {
    let value: Double
    let isMuted: Bool
    let accent: Color
    let onChange: (Double) -> Void

    @State private var isHovering = false
    @State private var isDragging = false

    private var effectiveValue: Double {
        isMuted ? 0.0 : min(1.0, max(0.0, value))
    }

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let fillW = w * CGFloat(effectiveValue)
            let thumbSize: CGFloat = (isDragging || isHovering) ? 10 : 8

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.14))
                    .frame(height: 3.5)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.72), accent, Color.white.opacity(0.95)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(0, fillW), height: 3.5)
                    .shadow(color: accent.opacity(isMuted ? 0.0 : 0.65), radius: 4)

                Circle()
                    .fill(Color.white.opacity(isMuted ? 0.55 : 0.96))
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: accent.opacity(isMuted ? 0.0 : 0.65), radius: 4)
                    .offset(x: min(max(0, fillW - thumbSize / 2), w - thumbSize))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        isDragging = true
                        let normalized = Double(gesture.location.x / w)
                        onChange(min(1.0, max(0.0, normalized)))
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.14)) {
                    isHovering = hovering
                }
            }
        }
        .frame(height: 18)
    }
}

/// Minimal Liquid Glass volume popover shown on clicking the sound orb in Full Studio or Compact Float.
struct VolumeControlPopover: View {
    @Bindable var vm: SolsticeViewModel

    private var shownPercent: Int {
        Int(((vm.isSoundPlaying ? vm.masterVolume : 0.0) * 100).rounded())
    }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                vm.toggleSound()
            } label: {
                Image(systemName: vm.isSoundPlaying ? "speaker.wave.2.fill" : "speaker.slash")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(vm.isSoundPlaying ? vm.atmosphere.accent : Color.white.opacity(0.45))
                    .frame(width: 26, height: 26)
                    .liquidGlass(
                        in: Circle(),
                        tint: vm.isSoundPlaying ? vm.atmosphere.accent : .white,
                        fillOpacity: 0.18
                    )
            }
            .buttonStyle(.plain)
            .help(vm.isSoundPlaying ? "Mute Soundscape (⌘M)" : "Unmute Soundscape (⌘M)")

            LiquidGlassVolumeScrubber(
                value: vm.masterVolume,
                isMuted: !vm.isSoundPlaying,
                accent: vm.atmosphere.accent,
                onChange: { vm.setMasterVolume($0) }
            )

            Text("\(shownPercent)%")
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color.white.opacity(0.72))
                .frame(width: 32, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 224)
        .background(vm.atmosphere.baseTop.opacity(0.95))
        .preferredColorScheme(.dark)
    }
}

/// Official Atelier Astra ("Aa") small mark rendered natively from brand/logo/aa-mark-small-dark.svg.
struct AtelierAstraMark: View {
    var size: CGFloat = 20

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height) / 512.0
            let bgRect = CGRect(x: 0, y: 0, width: sz.width, height: sz.height)
            let cr = 96.0 * s
            let bgPath = Path(roundedRect: bgRect, cornerRadius: cr)

            ctx.fill(bgPath, with: .color(Color(red: 7.0/255.0, green: 11.0/255.0, blue: 18.0/255.0)))
            ctx.fill(
                bgPath,
                with: .radialGradient(
                    Gradient(colors: [
                        Color(red: 1.0, green: 180.0/255.0, blue: 94.0/255.0).opacity(0.30),
                        Color(red: 79.0/255.0, green: 86.0/255.0, blue: 136.0/255.0).opacity(0.18),
                        .clear
                    ]),
                    center: CGPoint(x: sz.width * 0.15, y: sz.height * 1.05),
                    startRadius: 0,
                    endRadius: sz.width * 0.95
                )
            )
            ctx.fill(
                bgPath,
                with: .radialGradient(
                    Gradient(colors: [
                        Color(red: 63.0/255.0, green: 242.0/255.0, blue: 1.0).opacity(0.14),
                        .clear
                    ]),
                    center: CGPoint(x: sz.width * 0.85, y: sz.height * 0.05),
                    startRadius: 0,
                    endRadius: sz.width * 0.80
                )
            )

            var inner = ctx
            inner.scaleBy(x: s, y: s)
            inner.translateBy(x: -32, y: -18)
            inner.scaleBy(x: 1.06, y: 1.06)

            var aPath = Path()
            aPath.move(to: CGPoint(x: 108, y: 392))
            aPath.addLine(to: CGPoint(x: 196, y: 124))
            aPath.addLine(to: CGPoint(x: 284, y: 392))
            inner.stroke(
                aPath,
                with: .color(Color(red: 196.0/255.0, green: 244.0/255.0, blue: 1.0)),
                style: StrokeStyle(lineWidth: 58, lineCap: .round, lineJoin: .round)
            )

            var star = Path()
            star.move(to: CGPoint(x: 196, y: 254))
            star.addQuadCurve(to: CGPoint(x: 236, y: 294), control: CGPoint(x: 204.8, y: 285.2))
            star.addQuadCurve(to: CGPoint(x: 196, y: 334), control: CGPoint(x: 204.8, y: 302.8))
            star.addQuadCurve(to: CGPoint(x: 156, y: 294), control: CGPoint(x: 187.2, y: 302.8))
            star.addQuadCurve(to: CGPoint(x: 196, y: 254), control: CGPoint(x: 187.2, y: 285.2))
            star.closeSubpath()
            inner.fill(star, with: .color(Color(red: 1.0, green: 180.0/255.0, blue: 94.0/255.0)))

            let holoCyan = Color(red: 63.0/255.0, green: 242.0/255.0, blue: 1.0)
            let circleRect = CGRect(x: 374 - 54, y: 338 - 54, width: 108, height: 108)
            inner.stroke(Path(ellipseIn: circleRect), with: .color(holoCyan), lineWidth: 47.6)

            var stem = Path()
            stem.move(to: CGPoint(x: 428, y: 266))
            stem.addLine(to: CGPoint(x: 428, y: 392))
            inner.stroke(stem, with: .color(holoCyan), style: StrokeStyle(lineWidth: 47.6, lineCap: .round))
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * (96.0 / 512.0), style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.6)
        )
    }
}

struct AtelierAstraSignature: View {
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            AtelierAstraMark(size: 16)
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.60))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}
