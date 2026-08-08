// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Folderly",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "Folderly",
            targets: ["Folderly"]
        )
    ],
    targets: [
        .executableTarget(
            name: "Folderly"
        )
    ]
)
