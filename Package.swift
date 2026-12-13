// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SoTietKiem",
    defaultLocalization: "vi",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // xtool requires exactly one library product representing the main iOS app.
        .library(
            name: "SoTietKiem",
            targets: ["SoTietKiem"]
        ),
    ],
    targets: [
        .target(
            name: "SoTietKiemCore"
        ),
        .target(
            name: "SoTietKiem",
            dependencies: [
                "SoTietKiemCore",
            ]
        ),
        .testTarget(
            name: "SoTietKiemCoreTests",
            dependencies: [
                "SoTietKiemCore",
            ]
        ),
    ]
)
