/// `POST /me/photos` (and the other /me/photos routes): my photos in order.
nonisolated struct PhotosResponse: Decodable, Sendable {
    let photos: [Photo]
}
