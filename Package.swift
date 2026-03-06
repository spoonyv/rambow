// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Rambow",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Rambow", path: "Sources/Rambow")
    ]
)
