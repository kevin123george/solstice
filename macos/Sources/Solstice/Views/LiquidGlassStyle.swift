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
