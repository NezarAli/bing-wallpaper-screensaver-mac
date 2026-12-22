import Foundation
import ImageIO

public struct BingEntry: Equatable, Sendable {
    public let id: String
    public let title: String
    public let credit: String
    public let link: URL?
    /// Best first: 4K, then the 1080p version Bing always has.
    public let imageURLs: [URL]
}

public enum BingError: LocalizedError {
    case unexpectedReply, noImage

    public var errorDescription: String? {
        switch self {
        case .unexpectedReply: "Bing sent a reply Daybreak doesn't understand."
        case .noImage: "Bing's picture could not be downloaded."
        }
    }
}

public enum Bing {
    static let host = "https://www.bing.com"

    private struct Reply: Decodable {
        struct Image: Decodable {
            let url: String
            let urlbase: String
            let title: String?
            let copyright: String?
            let copyrightlink: String?
        }
        let images: [Image]
    }

    public static func parse(_ data: Data) throws -> BingEntry {
        guard let image = try? JSONDecoder().decode(Reply.self, from: data).images.first,
              image.urlbase.hasPrefix("/"), !image.urlbase.hasPrefix("//"),
              image.url.hasPrefix("/"), !image.url.hasPrefix("//")
        else { throw BingError.unexpectedReply }
        let link = image.copyrightlink.flatMap(URL.init(string:))
        return BingEntry(
            id: image.urlbase,
            title: image.title ?? "",
            credit: image.copyright ?? "",
            link: link?.scheme == "https" ? link : nil,
            imageURLs: [host + image.urlbase + "_UHD.jpg", host + image.url].compactMap(URL.init(string:))
        )
    }

    public static func today(region: Region) async throws -> BingEntry {
        let url = URL(string: "\(host)/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=\(region.id)")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try parse(data)
    }

    public static func download(_ entry: BingEntry) async throws -> Data {
        for url in entry.imageURLs {
            let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 60))
            if (response as? HTTPURLResponse)?.statusCode == 200, isImage(data) { return data }
        }
        throw BingError.noImage
    }

    static func isImage(_ data: Data) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return CGImageSourceGetStatus(source) == .statusComplete && CGImageSourceGetCount(source) > 0
    }
}
