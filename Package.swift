// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Meridian",
    platforms: [.macOS("27.0")],
    targets: [
        .executableTarget(
            name: "Meridian",
            path: "Sources/Meridian"
        )
    ]
)
