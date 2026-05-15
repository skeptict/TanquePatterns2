import Foundation

struct PatternStudioSessionStore {
    enum SessionStoreError: LocalizedError {
        case missingApplicationSupportDirectory

        var errorDescription: String? {
            switch self {
            case .missingApplicationSupportDirectory:
                "The TanquePatterns 2 application support directory is unavailable."
            }
        }
    }

    let baseDirectory: URL

    init(baseDirectory: URL? = nil) {
        self.baseDirectory = baseDirectory ?? Self.defaultBaseDirectory ?? FileManager.default.temporaryDirectory
    }

    var lastSessionURL: URL {
        baseDirectory.appendingPathComponent("LastSession.json")
    }

    func save(_ session: PatternStudioSession, to url: URL) throws {
        try ensureBaseDirectoryExists()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(session)
        try data.write(to: url, options: .atomic)
    }

    func load(from url: URL) throws -> PatternStudioSession {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(PatternStudioSession.self, from: data)
    }

    private func ensureBaseDirectoryExists() throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true, attributes: nil)
    }

    private static var defaultBaseDirectory: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("TanquePatterns2", isDirectory: true)
    }
}
