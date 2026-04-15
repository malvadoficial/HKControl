// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "HKControl",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "HKControl",
            targets: ["HKControl"]
        )
    ],
    targets: [
        .executableTarget(
            name: "HKControl"
        )
    ]
)
