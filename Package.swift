// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Snatch",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Snatch",
            path: "Sources/Snatch",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
