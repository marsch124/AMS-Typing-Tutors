import Foundation

/// Saves everything as one JSON file on this Mac, with a safety copy of each day's first state (the last 7 kept).
/// If the file can't be read, the newest safety copy that can be read is used instead — the bad file is kept aside.
public final class ProgressStore {
    public let folder: URL
    public var file: URL { folder.appendingPathComponent("progress.json") }
    public var safetyFolder: URL { folder.appendingPathComponent("Safety copies") }
    public static let keepCopies = 7

    public init(folder: URL) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: safetyFolder, withIntermediateDirectories: true)
    }

    /// The app's own folder in Application Support.
    public static func standard() -> ProgressStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return ProgressStore(folder: base.appendingPathComponent("AMS Typing Tutors"))
    }

    public func load() -> TypingProgress {
        let fm = FileManager.default
        guard fm.fileExists(atPath: file.path) else { return TypingProgress() }
        if let p = Self.decode(file) { return p }
        // Unreadable: keep it aside and fall back to the newest good copy.
        let aside = folder.appendingPathComponent("progress-unreadable-\(Self.stamp(Date())).json")
        try? fm.copyItem(at: file, to: aside)
        for copy in safetyCopies() { if let p = Self.decode(copy) { return p } }
        return TypingProgress()
    }

    public func save(_ p: TypingProgress, now: Date = Date()) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        // Before the first save of a day, the file as it was goes into the safety copies.
        let today = safetyFolder.appendingPathComponent("progress-\(Self.day(now)).json")
        if fm.fileExists(atPath: file.path), !fm.fileExists(atPath: today.path), Self.decode(file) != nil {
            try? fm.createDirectory(at: safetyFolder, withIntermediateDirectories: true)
            try? fm.copyItem(at: file, to: today)
            prune()
        }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        try enc.encode(p).write(to: file, options: .atomic)
    }

    public func safetyCopies() -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: safetyFolder, includingPropertiesForKeys: nil)) ?? []
        return items.filter { $0.lastPathComponent.hasPrefix("progress-") && $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    func prune() {
        for old in safetyCopies().dropFirst(Self.keepCopies) { try? FileManager.default.removeItem(at: old) }
    }

    static func decode(_ url: URL) -> TypingProgress? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try? dec.decode(TypingProgress.self, from: data)
    }

    static func day(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    static func stamp(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd-HHmmss"
        return f.string(from: d)
    }
}
