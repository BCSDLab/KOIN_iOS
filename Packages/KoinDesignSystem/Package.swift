// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KoinDesignSystem",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "KoinDesignSystem", targets: ["KoinDesignSystem"])
    ],
    targets: [
        .target(name: "KoinDesignSystem", resources: [.process("Resources")]),
        .testTarget(name: "KoinDesignSystemTests", dependencies: ["KoinDesignSystem"])
    ]
)
