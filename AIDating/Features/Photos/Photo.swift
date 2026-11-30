import Foundation

/// One of my photos (`GET /me`, `POST /me/photos`). `url` is a signed link valid for an hour:
/// use it right away, don't store it.
nonisolated struct Photo: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let url: URL
    /// 0 = main photo, first in Discover.
    let position: Int
    let width: Int
    let height: Int
}
