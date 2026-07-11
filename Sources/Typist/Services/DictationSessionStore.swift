import Foundation
import SQLite3

@MainActor
final class DictationSessionStore: ObservableObject {
    @Published private(set) var sessions: [DictationSession] = []

    private let databaseURL: URL
    private let audioStorage: AudioStorageService
    private let legacyHistoryURL: URL?
    private var database: OpaquePointer?

    init(
        databaseURL: URL = AppPaths.database,
        audioStorage: AudioStorageService = AudioStorageService(),
        legacyHistoryURL: URL? = AppPaths.legacyDirectory.appendingPathComponent("history.json")
    ) {
        self.databaseURL = databaseURL
        self.audioStorage = audioStorage
        self.legacyHistoryURL = legacyHistoryURL

        do {
            try openDatabase()
            try createSchema()
            try migrateLegacyHistoryIfNeeded()
            try refresh()
        } catch {
            assertionFailure(error.localizedDescription)
        }
    }

    deinit {
        sqlite3_close(database)
    }

    func create(_ session: DictationSession) throws {
        let sql = """
        INSERT INTO dictation_sessions (
            id, created_at, audio_file_path, raw_transcript, cleaned_transcript,
            transcription_engine, model_name, duration_seconds, source_app,
            paste_status, error_message
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        try execute(sql) { statement in
            self.bind(session.id.uuidString, at: 1, in: statement)
            sqlite3_bind_double(statement, 2, session.createdAt.timeIntervalSince1970)
            self.bind(session.audioFilePath, at: 3, in: statement)
            self.bind(session.rawTranscript, at: 4, in: statement)
            self.bind(session.cleanedTranscript, at: 5, in: statement)
            self.bind(session.transcriptionEngine, at: 6, in: statement)
            self.bind(session.modelName, at: 7, in: statement)
            sqlite3_bind_double(statement, 8, session.durationSeconds)
            self.bindOptional(session.sourceApp, at: 9, in: statement)
            self.bind(session.pasteStatus.rawValue, at: 10, in: statement)
            self.bindOptional(session.errorMessage, at: 11, in: statement)
        }
        try refresh()
    }

    func updateDuration(id: UUID, durationSeconds: Double) throws {
        try update(
            "UPDATE dictation_sessions SET duration_seconds = ? WHERE id = ?;"
        ) { statement in
            sqlite3_bind_double(statement, 1, durationSeconds)
            self.bind(id.uuidString, at: 2, in: statement)
        }
    }

    func updateRawTranscript(id: UUID, raw: String) throws {
        try update(
            "UPDATE dictation_sessions SET raw_transcript = ? WHERE id = ?;"
        ) { statement in
            self.bind(raw, at: 1, in: statement)
            self.bind(id.uuidString, at: 2, in: statement)
        }
    }

    func updateCleanedTranscript(id: UUID, cleaned: String) throws {
        try update(
            "UPDATE dictation_sessions SET cleaned_transcript = ? WHERE id = ?;"
        ) { statement in
            self.bind(cleaned, at: 1, in: statement)
            self.bind(id.uuidString, at: 2, in: statement)
        }
    }

    func updatePasteStatus(
        id: UUID,
        status: PasteStatus,
        errorMessage: String? = nil
    ) throws {
        try update(
            "UPDATE dictation_sessions SET paste_status = ?, error_message = ? WHERE id = ?;"
        ) { statement in
            self.bind(status.rawValue, at: 1, in: statement)
            self.bindOptional(errorMessage, at: 2, in: statement)
            self.bind(id.uuidString, at: 3, in: statement)
        }
    }

    func recordError(id: UUID, message: String) throws {
        try update(
            "UPDATE dictation_sessions SET error_message = ? WHERE id = ?;"
        ) { statement in
            self.bind(message, at: 1, in: statement)
            self.bind(id.uuidString, at: 2, in: statement)
        }
    }

    func delete(id: UUID) throws {
        if let session = sessions.first(where: { $0.id == id }) {
            try? audioStorage.deleteRecording(at: session.audioFilePath)
        }
        try update("DELETE FROM dictation_sessions WHERE id = ?;") { statement in
            self.bind(id.uuidString, at: 1, in: statement)
        }
        try refresh()
    }

    func clear() throws {
        for session in sessions {
            try audioStorage.deleteRecording(at: session.audioFilePath)
        }
        try execute("DELETE FROM dictation_sessions;")
        try refresh()
    }

    func refresh() throws {
        let sql = """
        SELECT id, created_at, audio_file_path, raw_transcript, cleaned_transcript,
               transcription_engine, model_name, duration_seconds, source_app,
               paste_status, error_message
        FROM dictation_sessions
        ORDER BY created_at DESC;
        """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            throw databaseError()
        }
        defer { sqlite3_finalize(statement) }

        var loaded: [DictationSession] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let id = UUID(uuidString: string(at: 0, in: statement)),
                  let status = PasteStatus(rawValue: string(at: 9, in: statement)) else {
                continue
            }
            loaded.append(
                DictationSession(
                    id: id,
                    createdAt: Date(timeIntervalSince1970: sqlite3_column_double(statement, 1)),
                    audioFilePath: string(at: 2, in: statement),
                    rawTranscript: string(at: 3, in: statement),
                    cleanedTranscript: string(at: 4, in: statement),
                    transcriptionEngine: string(at: 5, in: statement),
                    modelName: string(at: 6, in: statement),
                    durationSeconds: sqlite3_column_double(statement, 7),
                    sourceApp: optionalString(at: 8, in: statement),
                    pasteStatus: status,
                    errorMessage: optionalString(at: 10, in: statement)
                )
            )
        }
        sessions = loaded
    }

    private func openDatabase() throws {
        try FileManager.default.createDirectory(
            at: databaseURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard sqlite3_open(databaseURL.path, &database) == SQLITE_OK else {
            throw databaseError()
        }
        try execute("PRAGMA journal_mode = WAL;")
        try execute("PRAGMA foreign_keys = ON;")
    }

    private func createSchema() throws {
        try execute(
            """
            CREATE TABLE IF NOT EXISTS dictation_sessions (
                id TEXT PRIMARY KEY NOT NULL,
                created_at REAL NOT NULL,
                audio_file_path TEXT NOT NULL,
                raw_transcript TEXT NOT NULL DEFAULT '',
                cleaned_transcript TEXT NOT NULL DEFAULT '',
                transcription_engine TEXT NOT NULL,
                model_name TEXT NOT NULL,
                duration_seconds REAL NOT NULL DEFAULT 0,
                source_app TEXT,
                paste_status TEXT NOT NULL,
                error_message TEXT
            );
            """
        )
        try execute(
            "CREATE INDEX IF NOT EXISTS idx_dictation_sessions_created_at ON dictation_sessions(created_at DESC);"
        )
    }

    private func migrateLegacyHistoryIfNeeded() throws {
        guard sessionsCount() == 0, let legacyHistoryURL else { return }
        guard let data = try? Data(contentsOf: legacyHistoryURL),
              let snippets = try? JSONDecoder().decode([Snippet].self, from: data) else {
            return
        }
        for snippet in snippets {
            try createWithoutRefresh(
                DictationSession(
                    id: snippet.id,
                    createdAt: snippet.createdAt,
                    audioFilePath: "",
                    rawTranscript: snippet.text,
                    cleanedTranscript: snippet.text,
                    transcriptionEngine: "apple-speech-legacy",
                    modelName: "Apple Speech",
                    durationSeconds: 0,
                    sourceApp: nil,
                    pasteStatus: .legacy,
                    errorMessage: nil
                )
            )
        }
    }

    private func sessionsCount() -> Int {
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(
            database,
            "SELECT COUNT(*) FROM dictation_sessions;",
            -1,
            &statement,
            nil
        ) == SQLITE_OK, sqlite3_step(statement) == SQLITE_ROW else {
            return 0
        }
        return Int(sqlite3_column_int(statement, 0))
    }

    private func createWithoutRefresh(_ session: DictationSession) throws {
        let sql = """
        INSERT OR IGNORE INTO dictation_sessions (
            id, created_at, audio_file_path, raw_transcript, cleaned_transcript,
            transcription_engine, model_name, duration_seconds, source_app,
            paste_status, error_message
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        try execute(sql) { statement in
            self.bind(session.id.uuidString, at: 1, in: statement)
            sqlite3_bind_double(statement, 2, session.createdAt.timeIntervalSince1970)
            self.bind(session.audioFilePath, at: 3, in: statement)
            self.bind(session.rawTranscript, at: 4, in: statement)
            self.bind(session.cleanedTranscript, at: 5, in: statement)
            self.bind(session.transcriptionEngine, at: 6, in: statement)
            self.bind(session.modelName, at: 7, in: statement)
            sqlite3_bind_double(statement, 8, session.durationSeconds)
            self.bindOptional(session.sourceApp, at: 9, in: statement)
            self.bind(session.pasteStatus.rawValue, at: 10, in: statement)
            self.bindOptional(session.errorMessage, at: 11, in: statement)
        }
    }

    private func update(
        _ sql: String,
        bindValues: @escaping (OpaquePointer?) -> Void
    ) throws {
        try execute(sql, bindValues: bindValues)
        try refresh()
    }

    private func execute(
        _ sql: String,
        bindValues: ((OpaquePointer?) -> Void)? = nil
    ) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            throw databaseError()
        }
        defer { sqlite3_finalize(statement) }
        bindValues?(statement)
        guard sqlite3_step(statement) == SQLITE_DONE || sqlite3_column_count(statement) > 0 else {
            throw databaseError()
        }
    }

    private func bind(_ value: String, at index: Int32, in statement: OpaquePointer?) {
        sqlite3_bind_text(statement, index, value, -1, SQLITE_TRANSIENT)
    }

    private func bindOptional(_ value: String?, at index: Int32, in statement: OpaquePointer?) {
        if let value {
            bind(value, at: index, in: statement)
        } else {
            sqlite3_bind_null(statement, index)
        }
    }

    private func string(at index: Int32, in statement: OpaquePointer?) -> String {
        guard let text = sqlite3_column_text(statement, index) else { return "" }
        return String(cString: text)
    }

    private func optionalString(at index: Int32, in statement: OpaquePointer?) -> String? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else { return nil }
        return string(at: index, in: statement)
    }

    private func databaseError() -> TypistError {
        let message = database.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error."
        return .databaseFailed(message)
    }
}

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
