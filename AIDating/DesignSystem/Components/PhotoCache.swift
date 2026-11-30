import Foundation
import ImageIO
import SwiftUI

/// In-memory photo cache keyed by the photo's storage path, not the full URL. Photo links are
/// signed and expire after an hour, so every refetch of /me, Matches or Discover returns a new
/// URL for the same photo. Keying by path means a revisit shows the photo at once instead of
/// reloading it (which looked like a fade-in when switching tabs).
@MainActor
final class PhotoCache {
    static let shared = PhotoCache()

    private let images = NSCache<NSString, CGImageBox>()
    private var inFlight: [String: Task<CGImage?, Never>] = [:]

    private init() {
        images.countLimit = 150
    }

    /// Scheme, host and path: stable for one photo across re-signed links.
    static func key(for url: URL) -> String {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.query = nil
        components?.fragment = nil
        return components?.string ?? url.absoluteString
    }

    func cached(_ url: URL) -> CGImage? {
        images.object(forKey: Self.key(for: url) as NSString)?.image
    }

    /// Downloads and decodes once per photo; concurrent requests share one download.
    func image(for url: URL) async -> CGImage? {
        let key = Self.key(for: url)
        if let hit = images.object(forKey: key as NSString)?.image { return hit }
        if let running = inFlight[key] { return await running.value }
        let task = Task<CGImage?, Never> {
            guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
            return await Task.detached(priority: .userInitiated) { Self.decode(data) }.value
        }
        inFlight[key] = task
        let image = await task.value
        inFlight[key] = nil
        if let image { images.setObject(CGImageBox(image), forKey: key as NSString) }
        return image
    }

    nonisolated private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}

/// NSCache needs an object type.
private final class CGImageBox {
    let image: CGImage
    init(_ image: CGImage) { self.image = image }
}
