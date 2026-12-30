// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Deskappear",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "DesktopCore"),
        .executableTarget(
            name: "Deskappear",
            dependencies: ["DesktopCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "DesktopCoreTests", dependencies: ["DesktopCore"]),
    ]
)
