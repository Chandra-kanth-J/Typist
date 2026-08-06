// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Typist",
    platforms: [
        .macOS("13.3")
    ],
    products: [
        .executable(name: "Typist", targets: ["Typist"])
    ],
    targets: [
        .executableTarget(
            name: "Typist",
            dependencies: ["WhisperFramework"],
            path: "Sources/Typist",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("SwiftUI"),
                .linkedLibrary("sqlite3")
            ]
        ),
        .binaryTarget(
            name: "WhisperFramework",
            url: "https://github.com/ggml-org/whisper.cpp/releases/download/v1.8.6/whisper-v1.8.6-xcframework.zip",
            checksum: "654f6534b1d109cf1f53c3ac94de14d1aedbc08600bf9743e2b331c1619a863f"
        )
    ]
)
