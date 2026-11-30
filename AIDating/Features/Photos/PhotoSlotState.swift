import Foundation

/// The one photo slot on Add Photo: Empty / Uploading / Added / Error.
nonisolated enum PhotoSlotState: Equatable, Sendable {
    case empty
    /// Shown at once, dimmed, with progress 0…1. Continue is disabled.
    case uploading(LocalPhoto, progress: Double)
    /// Saved on the server. `remote` when it was already there (resumed session).
    case added(PhotoSource)
    /// Network failure: the photo stays, dimmed, with Try again.
    case failed(LocalPhoto)

    var isAdded: Bool {
        if case .added = self { true } else { false }
    }
}

/// Where the slot's image comes from.
nonisolated enum PhotoSource: Equatable, Sendable {
    case local(LocalPhoto)
    case remote(URL)
}
