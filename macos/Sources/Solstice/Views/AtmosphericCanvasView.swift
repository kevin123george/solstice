import AppKit
import SwiftUI

struct AtmosphericCanvasView: View {
    let atmosphere: Atmosphere
    let audioLevel: Double
    let isCompact: Bool
    let isTranslucentGlass: Bool
    let backdropOpacity: Double
    let desktopBlurEnabled: Bool
    let atmosphereIntensity: Double
    let pointerLocation: CGPoint?

    private var effectiveBackdropAlpha: Double {
        isTranslucentGlass ? min(1.0, max(0.08, backdropOpacity)) : 1.0
    }

    var body: some View {
        ZStack {
            if isTranslucentGlass && desktopBlurEnabled && effectiveBackdropAlpha < 0.99 {
                VibrancyBackdropView()
                    .opacity(min(1.0, max(0.15, (1.0 - effectiveBackdropAlpha) * 1.65)))
                    .ignoresSafeArea()
            }

            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    drawBaseGradient(in: &context, size: size)
                    drawAmbientOrbs(in: &context, size: size, t: t)
                    if !isCompact {
                        drawVolumetricRays(in: &context, size: size, t: t)
                    }
                    if let pointer = pointerLocation, !isCompact {
                        drawCursorBloom(in: &context, size: size, point: pointer)
                    }
                    context.opacity = atmosphereIntensity
                    drawAtmosphereScene(in: &context, size: size, t: t)
                    if !isCompact {
                        drawMicroGrain(in: &context, size: size, t: t)
                    }
                    context.opacity = 1.0
                    drawVignette(in: &context, size: size)
                }
            }
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
    }

    private func drawBaseGradient(in context: inout GraphicsContext, size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        let alpha = effectiveBackdropAlpha
        let grad = Gradient(stops: [
            .init(color: atmosphere.baseTop.opacity(alpha), location: 0.0),
            .init(color: atmosphere.baseMid.opacity(alpha), location: 0.48),
            .init(color: atmosphere.baseBottom.opacity(alpha), location: 1.0)
        ])
        context.fill(
            Path(rect),
            with: .linearGradient(
                grad,
                startPoint: CGPoint(x: size.width * 0.2, y: 0),
                endPoint: CGPoint(x: size.width * 0.8, y: size.height)
            )
        )
    }

    private func drawAmbientOrbs(in context: inout GraphicsContext, size: CGSize, t: Double) {
        let breath = 1.0 + sin(t * 0.38) * 0.06 + audioLevel * 0.15
        let orbScale = (0.35 + 0.65 * effectiveBackdropAlpha) * atmosphereIntensity
        let w = size.width
        let h = size.height

        let p1 = CGPoint(
            x: w * (0.24 + 0.13 * sin(t * 0.12)),
            y: h * (0.22 + 0.08 * cos(t * 0.09))
        )
        let r1 = max(w, h) * 0.58 * breath
        context.fill(
            Path(ellipseIn: CGRect(x: p1.x - r1, y: p1.y - r1, width: r1 * 2, height: r1 * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: atmosphere.glowColor.opacity(min(0.65, (0.34 + audioLevel * 0.12) * orbScale)), location: 0.0),
                    .init(color: atmosphere.glowColor.opacity(0.09 * orbScale), location: 0.45),
                    .init(color: .clear, location: 1.0)
                ]),
                center: p1,
                startRadius: 0,
                endRadius: r1
            )
        )

        let p2 = CGPoint(
            x: w * (0.78 + 0.10 * cos(t * 0.11)),
            y: h * (0.76 + 0.09 * sin(t * 0.13))
        )
        let r2 = max(w, h) * 0.50 * (1.0 + cos(t * 0.34) * 0.05)
        context.fill(
            Path(ellipseIn: CGRect(x: p2.x - r2, y: p2.y - r2, width: r2 * 2, height: r2 * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: atmosphere.secondaryAccent.opacity(0.26 * orbScale), location: 0.0),
                    .init(color: atmosphere.secondaryAccent.opacity(0.06 * orbScale), location: 0.42),
                    .init(color: .clear, location: 1.0)
                ]),
                center: p2,
                startRadius: 0,
                endRadius: r2
            )
        )
    }

    private func drawVolumetricRays(in context: inout GraphicsContext, size: CGSize, t: Double) {
        for i in 0..<3 {
            let fi = Double(i)
            let drift = sin(t * (0.12 + fi * 0.04) + fi * 2.1) * 38.0
            let topX = size.width * (0.18 + fi * 0.30) + drift
            let rayW = size.width * (0.17 + fi * 0.03)
            var path = Path()
            path.move(to: CGPoint(x: topX, y: -20))
            path.addLine(to: CGPoint(x: topX + rayW, y: -20))
            path.addLine(to: CGPoint(x: topX + rayW * 1.65 - size.width * 0.16, y: size.height * 0.85))
            path.addLine(to: CGPoint(x: topX - size.width * 0.16, y: size.height * 0.85))
            path.closeSubpath()

            let alpha = 0.034 + 0.016 * sin(t * 0.25 + fi * 1.8)
            context.fill(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        atmosphere.accent.opacity(alpha),
                        atmosphere.secondaryAccent.opacity(alpha * 0.4),
                        .clear
                    ]),
                    startPoint: CGPoint(x: topX, y: 0),
                    endPoint: CGPoint(x: topX, y: size.height * 0.85)
                )
            )
        }
    }

    private func drawCursorBloom(in context: inout GraphicsContext, size: CGSize, point: CGPoint) {
        let r = min(size.width, size.height) * 0.30
        context.fill(
            Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    atmosphere.accent.opacity(0.11),
                    atmosphere.secondaryAccent.opacity(0.04),
                    .clear
                ]),
                center: point,
                startRadius: 0,
                endRadius: r
            )
        )
    }

    private func drawMicroGrain(in context: inout GraphicsContext, size: CGSize, t: Double) {
        for i in 0..<46 {
            let fi = Double(i)
            let gx = fract(sin(fi * 91.3 + 17.1) * 43758.5) * size.width
            let gy = fract(sin(fi * 271.7 + 41.9) * 29182.3) * size.height
            let shimmer = 0.016 + 0.024 * (0.5 + 0.5 * sin(t * 0.6 + fi * 1.7))
            context.fill(
                Path(ellipseIn: CGRect(x: gx - 0.9, y: gy - 0.9, width: 1.8, height: 1.8)),
                with: .color(Color.white.opacity(shimmer))
            )
        }
    }

    private func drawAtmosphereScene(in context: inout GraphicsContext, size: CGSize, t: Double) {
        switch atmosphere.id {
        case .kyotoRain:
            drawKyotoRain(in: &context, size: size, t: t)
        case .alpineDawn:
            drawAlpineDawn(in: &context, size: size, t: t)
        case .midnightCabin:
            drawMidnightCabin(in: &context, size: size, t: t)
        case .nordicCoast:
            drawNordicCoast(in: &context, size: size, t: t)
        case .orbitalDrift:
            drawOrbitalDrift(in: &context, size: size, t: t)
        }
    }

    // MARK: - 1. Kyoto Rain
    private func drawKyotoRain(in context: inout GraphicsContext, size: CGSize, t: Double) {
        // Distant soft warm lantern bokeh orbs
        if !isCompact {
            for i in 0..<6 {
                let fi = Double(i)
                let bx = size.width * (0.10 + fract(sin(fi * 53.7) * 9123.1) * 0.80)
                let by = size.height * (0.62 + fract(sin(fi * 137.1) * 7312.9) * 0.30)
                let br = 30.0 + fract(fi * 0.43) * 42.0
                let pulse = 0.75 + 0.25 * sin(t * 0.55 + fi * 1.9)
                let col = i.isMultiple(of: 2) ? atmosphere.secondaryAccent : atmosphere.accent
                context.fill(
                    Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)),
                    with: .radialGradient(
                        Gradient(colors: [col.opacity(0.11 * pulse), .clear]),
                        center: CGPoint(x: bx, y: by),
                        startRadius: 0,
                        endRadius: br
                    )
                )
            }
        }

        // Tapered rain filaments with glistening droplet tips
        let count = isCompact ? 24 : 68
        for i in 0..<count {
            let fi = Double(i)
            let seed1 = fract(sin(fi * 127.1 + 311.7) * 43758.5453)
            let seed2 = fract(sin(fi * 269.5 + 183.3) * 43758.5453)
            let depth = 0.42 + 0.58 * fract(sin(fi * 419.2) * 19381.1)

            let speed = 250.0 * depth + 110.0
            let progress = fract(seed2 + (t * speed) / max(340.0, size.height + 140.0))
            let y = progress * (size.height + 140.0) - 70.0
            let x = (seed1 * (size.width + 160.0) - 80.0) - progress * 46.0
            let len = 20.0 + 36.0 * depth
            let start = CGPoint(x: x, y: y)
            let end = CGPoint(x: x - len * 0.12, y: y + len)

            var path = Path()
            path.move(to: start)
            path.addLine(to: end)

            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        .clear,
                        atmosphere.accent.opacity(0.05 + 0.16 * depth),
                        Color.white.opacity(0.09 + 0.18 * depth)
                    ]),
                    startPoint: start,
                    endPoint: end
                ),
                style: StrokeStyle(lineWidth: 0.65 + 0.55 * depth, lineCap: .round)
            )
        }

        if !isCompact {
            for i in 0..<7 {
                let fi = Double(i)
                let cycle = fract(t * 0.16 + fi * 0.143)
                let rx = fract(sin(fi * 73.1 + floor(t * 0.16 + fi * 0.143) * 19.7) * 43758.5) * size.width
                let ry = (0.56 + 0.36 * fract(sin(fi * 191.3) * 19231.2)) * size.height
                let radius = 5.0 + cycle * 44.0
                let alpha = sin(cycle * .pi) * 0.14
                context.stroke(
                    Path(ellipseIn: CGRect(x: rx - radius, y: ry - radius * 0.42, width: radius * 2, height: radius * 0.84)),
                    with: .color(atmosphere.accent.opacity(alpha)),
                    lineWidth: 0.85
                )
            }
        }
    }

    // MARK: - 2. Alpine Dawn
    private func drawAlpineDawn(in context: inout GraphicsContext, size: CGSize, t: Double) {
        let horizonY = size.height * 0.68
        let horizonRect = CGRect(x: 0, y: horizonY - size.height * 0.35, width: size.width, height: size.height * 0.7)
        context.fill(
            Path(horizonRect),
            with: .linearGradient(
                Gradient(colors: [
                    .clear,
                    atmosphere.accent.opacity(0.20),
                    atmosphere.secondaryAccent.opacity(0.10),
                    .clear
                ]),
                startPoint: CGPoint(x: 0, y: horizonRect.minY),
                endPoint: CGPoint(x: 0, y: horizonRect.maxY)
            )
        )

        let count = isCompact ? 18 : 48
        for i in 0..<count {
            let fi = Double(i)
            let sx = fract(sin(fi * 91.7) * 43758.5)
            let sy = fract(sin(fi * 213.3) * 29182.1)
            let driftX = fract(sx + t * (0.007 + 0.005 * fract(fi * 0.37)))
            let y = (1.0 - fract(sy + t * (0.011 + 0.008 * fract(fi * 0.61)))) * size.height
            let x = driftX * size.width + sin(t * 0.65 + fi) * 18.0
            let r = 1.1 + 2.2 * fract(sin(fi * 47.2) * 8192.4)
            let twinkle = 0.25 + 0.65 * (0.5 + 0.5 * sin(t * 1.2 + fi * 2.1))

            context.fill(
                Path(ellipseIn: CGRect(x: x - r * 2.5, y: y - r * 2.5, width: r * 5.0, height: r * 5.0)),
                with: .color(atmosphere.accent.opacity(twinkle * 0.15))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(Color.white.opacity(twinkle * 0.56))
            )
        }
    }

    // MARK: - 3. Midnight Cabin
    private func drawMidnightCabin(in context: inout GraphicsContext, size: CGSize, t: Double) {
        let flicker = 0.86 + 0.14 * sin(t * 2.2 + sin(t * 4.8)) + audioLevel * 0.22
        let center = CGPoint(x: size.width * 0.5, y: size.height * 1.06)
        let rad = max(size.width, size.height) * 0.65
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - rad, y: center.y - rad, width: rad * 2, height: rad * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    atmosphere.glowColor.opacity(0.40 * flicker),
                    atmosphere.accent.opacity(0.14 * flicker),
                    .clear
                ]),
                center: center,
                startRadius: 0,
                endRadius: rad
            )
        )

        let count = isCompact ? 16 : 46
        for i in 0..<count {
            let fi = Double(i)
            let sx = fract(sin(fi * 141.3) * 43758.5)
            let speed = 0.04 + 0.06 * fract(sin(fi * 83.7) * 9182.3)
            let life = fract(t * speed + fract(sin(fi * 51.1) * 12345.6))
            let y = size.height * (1.05 - life * 1.15)
            let sway = sin(t * 1.1 + fi * 1.9 + life * 4.0) * (16.0 + 22.0 * life)
            let x = (0.12 + sx * 0.76) * size.width + sway
            let alpha = sin(life * .pi) * 0.82
            let r = (1.1 + 1.8 * fract(fi * 0.29)) * (1.0 - life * 0.45)

            context.fill(
                Path(ellipseIn: CGRect(x: x - r * 2.8, y: y - r * 2.8, width: r * 5.6, height: r * 5.6)),
                with: .color(atmosphere.glowColor.opacity(alpha * 0.24))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(atmosphere.secondaryAccent.opacity(alpha))
            )
        }
    }

    // MARK: - 4. Nordic Coast
    private func drawNordicCoast(in context: inout GraphicsContext, size: CGSize, t: Double) {
        let layers = isCompact ? 2 : 4
        for layer in 0..<layers {
            let fl = Double(layer)
            let baseY = size.height * (0.68 + fl * 0.085)
            let amp = (12.0 + fl * 7.0) * (1.0 + audioLevel * 0.4)
            let freq = 0.0055 - fl * 0.0007
            let speed = 0.38 + fl * 0.14

            var path = Path()
            var crest = Path()
            path.move(to: CGPoint(x: 0, y: size.height))
            let steps = 48
            for s in 0...steps {
                let x = size.width * Double(s) / Double(steps)
                let wave = sin(x * freq + t * speed + fl * 1.7) * amp
                    + cos(x * freq * 1.7 - t * speed * 0.65 + fl) * (amp * 0.4)
                let pt = CGPoint(x: x, y: baseY + wave)
                path.addLine(to: pt)
                if s == 0 { crest.move(to: pt) } else { crest.addLine(to: pt) }
            }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.closeSubpath()

            context.fill(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        atmosphere.accent.opacity(0.11 + fl * 0.03),
                        atmosphere.baseBottom.opacity(0.36 + fl * 0.08)
                    ]),
                    startPoint: CGPoint(x: 0, y: baseY - amp),
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
            context.stroke(
                crest,
                with: .color(Color.white.opacity(0.10 + fl * 0.025)),
                lineWidth: 0.8
            )
        }
    }

    // MARK: - 5. Orbital Drift
    private func drawOrbitalDrift(in context: inout GraphicsContext, size: CGSize, t: Double) {
        let count = isCompact ? 24 : 88
        for i in 0..<count {
            let fi = Double(i)
            let x = fract(sin(fi * 127.1) * 43758.5) * size.width
            let y = fract(sin(fi * 311.7) * 29831.2) * size.height
            let twinkle = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * (0.7 + fract(fi * 0.37) * 1.5) + fi))
            let r = 0.65 + 1.25 * fract(sin(fi * 71.3) * 9912.3)

            context.fill(
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                with: .color(Color.white.opacity(twinkle * 0.62))
            )
        }

        for band in 0..<2 {
            let fb = Double(band)
            var ribbon = Path()
            let steps = 44
            let midY = size.height * (0.26 + fb * 0.14)
            for s in 0...steps {
                let u = Double(s) / Double(steps)
                let x = u * size.width
                let y = midY
                    + sin(u * (4.6 + fb * 1.1) + t * (0.28 - fb * 0.08) + fb) * (size.height * 0.09)
                    + cos(u * 8.0 - t * 0.18 + fb * 2.0) * (size.height * 0.04)
                if s == 0 {
                    ribbon.move(to: CGPoint(x: x, y: y))
                } else {
                    ribbon.addLine(to: CGPoint(x: x, y: y))
                }
            }
            context.stroke(
                ribbon,
                with: .linearGradient(
                    Gradient(colors: [
                        .clear,
                        (band == 0 ? atmosphere.secondaryAccent : atmosphere.accent).opacity(0.22 + audioLevel * 0.14),
                        (band == 0 ? atmosphere.accent : atmosphere.secondaryAccent).opacity(0.28 + audioLevel * 0.14),
                        .clear
                    ]),
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: size.width, y: midY)
                ),
                style: StrokeStyle(lineWidth: isCompact ? 16 : (band == 0 ? 46 : 28), lineCap: .round, lineJoin: .round)
            )
        }
    }

    private func drawVignette(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let r = hypot(size.width, size.height) * 0.62
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: .clear, location: 0.38),
                    .init(color: Color.black.opacity(0.44 * effectiveBackdropAlpha), location: 1.0)
                ]),
                center: center,
                startRadius: 0,
                endRadius: r
            )
        )
    }

    @inline(__always)
    private func fract(_ x: Double) -> Double {
        x - floor(x)
    }
}

/// Native macOS desktop translucency material behind the living atmosphere when Glass Mode is enabled.
private struct VibrancyBackdropView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
