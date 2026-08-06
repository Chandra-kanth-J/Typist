import Foundation

struct AudioStorageService {
    private let rootDirectory: URL
    private let calendar: Calendar

    init(
        rootDirectory: URL = AppPaths.recordings,
        calendar: Calendar = .current
    ) {
        self.rootDirectory = rootDirectory
        self.calendar = calendar
    }

    func recordingURL(sessionID: UUID, createdAt: Date) throws -> URL {
        let components = calendar.dateComponents([.year, .month, .day], from: createdAt)
        guard let year = components.year,
              let month = components.month,
              let day = components.day else {
            throw TypistError.audioStorageFailed("Could not determine the recording date.")
        }

        let dateDirectory = String(format: "%04d-%02d-%02d", year, month, day)
        let directory = rootDirectory.appendingPathComponent(dateDirectory, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent("\(sessionID.uuidString).wav")
    }

    func deleteRecording(at path: String) throws {
        guard !path.isEmpty else { return }
        let root = rootDirectory.standardizedFileURL.path
        let file = URL(fileURLWithPath: path).standardizedFileURL
        guard file.path.hasPrefix(root + "/") else {
            throw TypistError.audioStorageFailed("Refused to delete a file outside Typist recordings.")
        }
        if FileManager.default.fileExists(atPath: file.path) {
            try FileManager.default.removeItem(at: file)
        }
    }
}
