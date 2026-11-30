import Foundation

/// A prepared JPEG the user just picked, shown before (and while) it uploads.
/// Equal by `id`, so comparing states never compares megabytes of data.
nonisolated struct LocalPhoto: Equatable, Sendable {
    let id = UUID()
    let jpeg: Data

    static func == (lhs: LocalPhoto, rhs: LocalPhoto) -> Bool { lhs.id == rhs.id }
}
