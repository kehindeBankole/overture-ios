import Foundation

/// Real `POST /me/photos` (multipart, one file field named "photo"). Uses the authorized client.
nonisolated struct LivePhotosService: PhotosService {
    let client: APIClient

    func upload(jpeg: Data, progress: @escaping @Sendable (Double) -> Void) async throws -> [Photo] {
        let file = MultipartFile(field: "photo", fileName: "photo.jpg", mimeType: "image/jpeg", data: jpeg)
        let response: PhotosResponse = try await client.upload("me/photos", file: file, progress: progress)
        return response.photos
    }

    func delete(_ photoId: String) async throws -> [Photo] {
        let response: PhotosResponse = try await client.delete("me/photos/\(photoId)")
        return response.photos
    }

    func reorder(_ photoIds: [String]) async throws -> [Photo] {
        let response: PhotosResponse = try await client.put("me/photos/order", body: PhotoOrder(photoIds: photoIds))
        return response.photos
    }
}

/// `PUT /me/photos/order` body.
private nonisolated struct PhotoOrder: Encodable {
    let photoIds: [String]
}
