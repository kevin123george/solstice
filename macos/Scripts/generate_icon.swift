import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: swift generate_icon.swift <output_icns_path> [preview_png_path]\n", stderr)
    exit(1)
}

let outputICNS = URL(fileURLWithPath: CommandLine.arguments[1])
let previewPNG: URL? = CommandLine.arguments.count > 2 ? URL(fileURLWithPath: CommandLine.arguments[2]) : nil
try FileManager.default.createDirectory(at: outputICNS.deletingLastPathComponent(), withIntermediateDirectories: true)

func renderIconPNGData(pixelSize: Int) -> Data? {
    let size = CGFloat(pixelSize)
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    // macOS icon inset + continuous rounded squircle
    let margin = size * 0.092
    let cardRect = CGRect(x: margin, y: margin, width: size - margin * 2, height: size - margin * 2)
    let cornerRadius = cardRect.width * 0.225
    let cardPath = CGPath(roundedRect: cardRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Soft drop shadow beneath icon card
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.018), blur: size * 0.042, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.42))
    ctx.addPath(cardPath)
    ctx.setFillColor(CGColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to rounded icon card
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()

    // Deep twilight indigo-to-obsidian backdrop gradient
    if let bgGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.10, green: 0.14, blue: 0.24, alpha: 1.0),
            CGColor(red: 0.07, green: 0.09, blue: 0.17, alpha: 1.0),
            CGColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    ) {
        ctx.drawLinearGradient(
            bgGrad,
            start: CGPoint(x: cardRect.minX, y: cardRect.maxY),
            end: CGPoint(x: cardRect.maxX, y: cardRect.minY),
            options: []
        )
    }

    // Warm rose-gold lower horizon atmospheric bloom
    let center = CGPoint(x: size * 0.5, y: size * 0.5)
    if let warmGlow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.99, green: 0.68, blue: 0.42, alpha: 0.44),
            CGColor(red: 0.92, green: 0.48, blue: 0.52, alpha: 0.15),
            CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.48, 1.0]
    ) {
        ctx.drawRadialGradient(
            warmGlow,
            startCenter: CGPoint(x: size * 0.5, y: size * 0.34),
            startRadius: 0,
            endCenter: CGPoint(x: size * 0.5, y: size * 0.34),
            endRadius: size * 0.46,
            options: []
        )
    }

    // Cool aurora upper bloom
    if let coolGlow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.42, green: 0.78, blue: 0.98, alpha: 0.36),
            CGColor(red: 0.48, green: 0.52, blue: 0.96, alpha: 0.10),
            CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    ) {
        ctx.drawRadialGradient(
            coolGlow,
            startCenter: CGPoint(x: size * 0.5, y: size * 0.68),
            startRadius: 0,
            endCenter: CGPoint(x: size * 0.5, y: size * 0.68),
            endRadius: size * 0.42,
            options: []
        )
    }

    // Subtle 24 precision dial ticks around the solstice emblem
    let outerTickR = size * 0.325
    for i in 0..<24 {
        let angle = CGFloat(i) / 24.0 * 2.0 * .pi
        let isMajor = i % 6 == 0
        let innerTickR = outerTickR - size * (isMajor ? 0.028 : 0.015)
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: isMajor ? 0.48 : 0.20))
        ctx.setLineWidth(max(1.0, size * (isMajor ? 0.0085 : 0.0045)))
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: center.x + cos(angle) * innerTickR, y: center.y + sin(angle) * innerTickR))
        ctx.addLine(to: CGPoint(x: center.x + cos(angle) * outerTickR, y: center.y + sin(angle) * outerTickR))
        ctx.strokePath()
    }

    // Luminous Solstice Eclipse Ring
    let ringR = size * 0.225
    let ringWidth = size * 0.044
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: size * 0.045, color: CGColor(red: 0.98, green: 0.75, blue: 0.52, alpha: 0.75))
    let ringPath = CGMutablePath()
    ringPath.addArc(center: center, radius: ringR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    let strokedRing = ringPath.copy(strokingWithWidth: ringWidth, lineCap: .round, lineJoin: .round, miterLimit: 4)
    ctx.addPath(strokedRing)
    ctx.clip()

    if let ringGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 1.00, green: 0.96, blue: 0.88, alpha: 1.0),
            CGColor(red: 0.99, green: 0.72, blue: 0.46, alpha: 1.0),
            CGColor(red: 0.50, green: 0.84, blue: 0.98, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    ) {
        ctx.drawLinearGradient(
            ringGrad,
            start: CGPoint(x: center.x - ringR, y: center.y + ringR),
            end: CGPoint(x: center.x + ringR, y: center.y - ringR),
            options: []
        )
    }
    ctx.restoreGState()

    // Soft glowing inner glass orb
    let coreR = size * 0.115
    if let coreGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 1.0, green: 0.95, blue: 0.88, alpha: 0.34),
            CGColor(red: 0.56, green: 0.82, blue: 0.98, alpha: 0.09),
            CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.65, 1.0]
    ) {
        ctx.drawRadialGradient(
            coreGrad,
            startCenter: CGPoint(x: center.x, y: center.y + coreR * 0.2),
            startRadius: 0,
            endCenter: center,
            endRadius: coreR * 1.4,
            options: []
        )
    }

    // Crisp translucent top-edge glass bevel stroke
    ctx.addPath(cardPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.24))
    ctx.setLineWidth(max(1.0, size * 0.008))
    ctx.strokePath()

    ctx.restoreGState()

    let mutableData = NSMutableData()
    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithData(mutableData, UTType.png.identifier as CFString, 1, nil)
    else { return nil }

    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return mutableData as Data
}

// Apple ICNS container chunks backed by crisp RGBA PNGs across all Retina resolutions
let icnsChunks: [(String, Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var renderedBySize: [Int: Data] = [:]
var body = Data()

for (ostype, px) in icnsChunks {
    let pngData: Data
    if let cached = renderedBySize[px] {
        pngData = cached
    } else {
        guard let fresh = renderIconPNGData(pixelSize: px) else {
            fputs("Failed to render \(px)x\(px) icon\n", stderr)
            exit(1)
        }
        renderedBySize[px] = fresh
        pngData = fresh
    }

    var chunkLen = UInt32(8 + pngData.count).bigEndian
    body.append(contentsOf: ostype.utf8)
    withUnsafeBytes(of: &chunkLen) { body.append(contentsOf: $0) }
    body.append(pngData)
}

var icnsData = Data()
var totalLen = UInt32(8 + body.count).bigEndian
icnsData.append(contentsOf: "icns".utf8)
withUnsafeBytes(of: &totalLen) { icnsData.append(contentsOf: $0) }
icnsData.append(body)

try icnsData.write(to: outputICNS, options: .atomic)
if let previewPNG, let heroPNG = renderedBySize[1024] {
    try heroPNG.write(to: previewPNG, options: .atomic)
}

print("Generated native ICNS (\(icnsData.count) bytes) at \(outputICNS.path)")
