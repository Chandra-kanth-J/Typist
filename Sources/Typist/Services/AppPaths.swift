import Foundation

enum AppPaths {
    static let applicationSupport: URL = {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]
        let directory = base.appendingPathComponent("Typist", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory
    }()

    static let database = applicationSupport.appendingPathComponent("typist.sqlite")
    static let recordings = applicationSupport.appendingPathComponent("Recordings", isDirectory: true)
    static let models = applicationSupport.appendingPathComponent("Models", isDirectory: true)
    static let tools = applicationSupport.appendingPathComponent("Tools", isDirectory: true)
    static let settings = applicationSupport.appendingPathComponent("settings.json")

    static let legacyDirectory = FileManager.default.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
    )[0].appendingPathComponent("VoiceSnippet", isDirectory: true)
}
