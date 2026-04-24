// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LibPictSwift",
    platforms: [
        .iOS(.v12),
        .macOS(.v10_13),
    ],
    products: [
        .library(name: "LibPictSwift", targets: ["LibPictSwift"]),
    ],
    targets: [
        .target(
            name: "CLibPict",
            cSettings: [
                .headerSearchPath("include"),
                .headerSearchPath("../../vendor/libpict/src"),
            ],
            linkerSettings: [
                .linkedLibrary("pthread"),
            ]
        ),
        .target(
            name: "LibPictSwift",
            dependencies: ["CLibPict"]
        ),
        .testTarget(
            name: "LibPictSwiftTests",
            dependencies: ["LibPictSwift"]
        ),
    ]
)
