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
        .binaryTarget(
            name: "CLibPict",
            url: "https://github.com/lbr77/libpict-spm/releases/download/latest/CLibPict.xcframework.zip",
            checksum: "9585bb37f3cf43372f78b1ec0f906dea97f4a8d55a9b9018a999714cc1309e2f"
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
