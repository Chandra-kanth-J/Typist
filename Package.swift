// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Typist",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Typist", targets: ["Typist"])
    ],
    targets: [
        .executableTarget(
            name: "Typist",
            path: "Sources/Typist",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("Speech"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
