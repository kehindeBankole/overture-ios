import Foundation

/// My photos. Live: `LivePhotosService`. Test double: `MockPhotosService` (test target).
nonisolated protocol PhotosService: Sendable {
    /// Uploads a JPEG and returns all my photos. `progress` reports 0…1 while sending.
    /// UNSUPPORTED_PHOTO (400), FILE_TOO_LARGE (413), PHOTO_LIMIT_REACHED (409).
    func upload(jpeg: Data, progress: @escaping @Sendable (Double) -> Void) async throws -> [Photo]
    /// Later photos move up. Deleting the last one sends onboarding back to "photo".
    func delete(_ photoId: String) async throws -> [Photo]
    /// Must list every current id, in the new order; otherwise PHOTO_ORDER_MISMATCH (409).
    func reorder(_ photoIds: [String]) async throws -> [Photo]
}
