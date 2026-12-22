import Foundation

/// The picture on screen now. Saved as current.json, which the screen saver reads too.
public struct DailyPicture: Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let credit: String
    public let link: URL?
    public let fileName: String
    /// The edition it came from. Missing in files saved by version 1.0.
    public var region: String?
    /// When Bing was last asked and this was its newest picture.
    public var updated: Date

    public init(entry: BingEntry, region: Region, fileName: String, updated: Date) {
        id = entry.id
        title = entry.title
        credit = entry.credit
        link = entry.link
        self.fileName = fileName
        self.region = region.id
        self.updated = updated
    }
}

/// Daybreak's own folder. It holds one picture at a time.
public struct Library: Sendable {
    public let folder: URL

    public static let standard = Library(
        folder: FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/Daybreak", directoryHint: .isDirectory))

    public init(folder: URL) { self.folder = folder }

    private var record: URL { folder.appending(path: "current.json") }

    public func file(_ picture: DailyPicture) -> URL { folder.appending(path: picture.fileName) }

    public func load() -> DailyPicture? {
        guard let data = try? Data(contentsOf: record),
              let picture = try? JSONDecoder().decode(DailyPicture.self, from: data),
              FileManager.default.fileExists(atPath: file(picture).path)
        else { return nil }
        return picture
    }

    public func save(_ picture: DailyPicture) throws {
        try JSONEncoder().encode(picture).write(to: record, options: .atomic)
    }

    /// Writes the image under a new name each time: macOS ignores a changed file with the same name.
    public func add(_ image: Data) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "bing-\(UUID().uuidString.prefix(8)).jpg")
        try image.write(to: url, options: .atomic)
        return url
    }

    /// Deletes earlier pictures. Only touches files Daybreak named itself.
    public func removeAll(except keep: String) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where name.hasPrefix("bing-") && name.hasSuffix(".jpg") && name != keep {
            try? FileManager.default.removeItem(at: folder.appending(path: name))
        }
    }
}
