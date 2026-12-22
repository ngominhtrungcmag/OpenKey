// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OpenKeyAITests",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "OpenKeyAI"),
        .testTarget(name: "OpenKeyAITests", dependencies: ["OpenKeyAI"], path: "Tests")
    ]
)
