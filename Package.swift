// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DirtyType",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "DirtyType", targets: ["DirtyType"])],
    targets: [
        .executableTarget(name: "DirtyType", resources: [.process("Resources")]),
        .testTarget(name: "DirtyTypeTests", dependencies: ["DirtyType"]),
    ]
)
