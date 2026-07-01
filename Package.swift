// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CCStatus",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "CCStatusCore",
            targets: ["CCStatusCore"]
        ),
        .executable(
            name: "CCStatus",
            targets: ["CCStatus"]
        )
    ],
    targets: [
        .target(
            name: "CCStatusCore"
        ),
        .executableTarget(
            name: "CCStatus",
            dependencies: ["CCStatusCore"]
        )
    ]
)
