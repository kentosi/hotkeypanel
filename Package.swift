// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HotkeyPanel",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "HotkeyPanel",
            path: "Sources/HotkeyPanel"
        )
    ]
)
