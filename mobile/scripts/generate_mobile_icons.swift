import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: swift generate_mobile_icons.swift <SolsticeMobile_root>\n", stderr)
    exit(1)
}

let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

func renderMobileIcon(pixelSize: Int, roundedForAndroid: Bool) -> Data? {
    let size = CGFloat(pixelSize)
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = roundedForAndroid
        ? CGImageAlphaInfo.premultipliedLast.rawValue
        : CGImageAlphaInfo.noneSkipLast.rawValue // iOS App Store icons must be opaque RGB

    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else { return nil }

    let fullRect = CGRect(x: 0, y: 0, width: size, height: size)
    if roundedForAndroid {
        let inset = size * 0.04
        let card = fullRect.insetBy(dx: inset, dy: inset)
        let path = CGPath(roundedRect: card, cornerWidth: card.width * 0.24, cornerHeight: card.height * 0.24, transform: nil)
        ctx.addPath(path)
        ctx.clip()
    }

    // Deep twilight backdrop
    if let bgGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.10, green: 0.14, blue: 0.24, alpha: 1.0),
            CGColor(red: 0.07, green: 0.09, blue: 0.17, alpha: 1.0),
            CGColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    ) {
        ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])
    }

    let center = CGPoint(x: size * 0.5, y: size * 0.5)

    // Warm rose-gold glow
    if let warmGlow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.99, green: 0.68, blue: 0.42, alpha: 0.45),
            CGColor(red: 0.92, green: 0.48, blue: 0.52, alpha: 0.14),
            CGColor(red: 0, green: 0, blue: 0, alpha: 0)
        ] as CFArray,
        locations: [0.0, 0.5, 1.0]
    ) {
        ctx.drawRadialGradient(
            warmGlow,
            startCenter: CGPoint(x: size * 0.5, y: size * 0.34),
            startRadius: 0,
            endCenter: CGPoint(x: size * 0.5, y: size * 0.34),
            endRadius: size * 0.52,
            options: []
        )
    }

    // Cool aurora glow
    if let coolGlow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.42, green: 0.78, blue: 0.98, alpha: 0.36),
            CGColor(red: 0.48, green: 0.52, blue: 0.96, alpha: 0.10),
            CGColor(red: 0, green: 0, blue: 0, alpha: 0)
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    ) {
        ctx.drawRadialGradient(
            coolGlow,
            startCenter: CGPoint(x: size * 0.5, y: size * 0.68),
            startRadius: 0,
            endCenter: CGPoint(x: size * 0.5, y: size * 0.68),
            endRadius: size * 0.46,
            options: []
        )
    }

    // 24 precision dial ticks
    let outerTickR = size * 0.37
    for i in 0..<24 {
        let angle = CGFloat(i) / 24.0 * 2.0 * .pi
        let isMajor = i % 6 == 0
        let innerTickR = outerTickR - size * (isMajor ? 0.034 : 0.018)
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: isMajor ? 0.50 : 0.22))
        ctx.setLineWidth(max(1.0, size * (isMajor ? 0.010 : 0.005)))
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: center.x + cos(angle) * innerTickR, y: center.y + sin(angle) * innerTickR))
        ctx.addLine(to: CGPoint(x: center.x + cos(angle) * outerTickR, y: center.y + sin(angle) * outerTickR))
        ctx.strokePath()
    }

    // Luminous Solstice Eclipse Ring
    let ringR = size * 0.255
    let ringW = size * 0.052
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: size * 0.05, color: CGColor(red: 0.98, green: 0.75, blue: 0.52, alpha: 0.78))
    let ringPath = CGMutablePath()
    ringPath.addArc(center: center, radius: ringR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    let stroked = ringPath.copy(strokingWithWidth: ringW, lineCap: .round, lineJoin: .round, miterLimit: 4)
    ctx.addPath(stroked)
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

    let out = NSMutableData()
    guard let img = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(dest, img, nil)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return out as Data
}

// 1. Replace iOS AppIcon.appiconset PNGs
let iosIconDir = root.appendingPathComponent("ios/Runner/Assets.xcassets/AppIcon.appiconset")
let iosSpecs: [(String, Int)] = [
    ("Icon-App-20x20@1x.png", 20),
    ("Icon-App-20x20@2x.png", 40),
    ("Icon-App-20x20@3x.png", 60),
    ("Icon-App-29x29@1x.png", 29),
    ("Icon-App-29x29@2x.png", 58),
    ("Icon-App-29x29@3x.png", 87),
    ("Icon-App-40x40@1x.png", 40),
    ("Icon-App-40x40@2x.png", 80),
    ("Icon-App-40x40@3x.png", 120),
    ("Icon-App-60x60@2x.png", 120),
    ("Icon-App-60x60@3x.png", 180),
    ("Icon-App-76x76@1x.png", 76),
    ("Icon-App-76x76@2x.png", 152),
    ("Icon-App-83.5x83.5@2x.png", 167),
    ("Icon-App-1024x1024@1x.png", 1024)
]

for (name, px) in iosSpecs {
    guard let png = renderMobileIcon(pixelSize: px, roundedForAndroid: false) else { exit(1) }
    try png.write(to: iosIconDir.appendingPathComponent(name), options: .atomic)
}

// 2. Replace Android mipmap launcher icons
let androidSpecs: [(String, Int)] = [
    ("android/app/src/main/res/mipmap-mdpi/ic_launcher.png", 48),
    ("android/app/src/main/res/mipmap-hdpi/ic_launcher.png", 72),
    ("android/app/src/main/res/mipmap-xhdpi/ic_launcher.png", 96),
    ("android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png", 144),
    ("android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png", 192)
]

for (relPath, px) in androidSpecs {
    guard let png = renderMobileIcon(pixelSize: px, roundedForAndroid: true) else { exit(1) }
    let url = root.appendingPathComponent(relPath)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try png.write(to: url, options: .atomic)
}

print("Generated iOS & Android Solstice app icons successfully.")
