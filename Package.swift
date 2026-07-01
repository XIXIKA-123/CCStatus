// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ClaudeCodeStatusFloat",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ClaudeCodeStatusCore",
            targets: ["ClaudeCodeStatusCore"]
        ),
        .executable(
            name: "ClaudeCodeStatusFloat",
            targets: ["ClaudeCodeStatusFloat"]
        ),
        .executable(
            name: "ClaudeCodeStatusCoreChecks",
            targets: ["ClaudeCodeStatusCoreChecks"]
        )
    ],
    targets: [
        .target(
            name: "ClaudeCodeStatusCore"
        ),
        .executableTarget(
            name: "ClaudeCodeStatusFloat",
            dependencies: ["ClaudeCodeStatusCore"]
        ),
        .executableTarget(
            name: "ClaudeCodeStatusCoreChecks",
            dependencies: ["ClaudeCodeStatusCore"]
        )
    ]
)
