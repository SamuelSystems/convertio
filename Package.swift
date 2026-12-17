// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Convertio",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ConvertioCore", path: "Sources/ConvertioCore"),
        .executableTarget(name: "Convertio", dependencies: ["ConvertioCore"], path: "Sources/Convertio"),
        .testTarget(name: "ConvertioTests", dependencies: ["ConvertioCore"], path: "Tests/ConvertioTests"),
    ]
)
