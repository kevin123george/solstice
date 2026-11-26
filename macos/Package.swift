// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Solstice",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Solstice", targets: ["Solstice"])
    ],
    targets: [
        .executableTarget(
            name: "Solstice",
            path: "Sources/Solstice",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        )
    ]
)
