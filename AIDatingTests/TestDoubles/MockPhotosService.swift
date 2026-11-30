import Foundation
@testable import AIDating

/// In-memory photo uploads. Queue errors with `failNext`; reports progress 0.5 then 1.
actor MockPhotosService: PhotosService {
    private var errors: [any Error] = []
    private(set) var uploads: [Data] = []
    private(set) var list: [Photo] = []

    init(existing: [Photo] = []) {
        list = existing
    }

    func failNext(with error: any Error) {
        errors.append(error)
    }

    func upload(jpeg: Data, progress: @escaping @Sendable (Double) -> Void) async throws -> [Photo] {
        if !errors.isEmpty { throw errors.removeFirst() }
        progress(0.5)
        progress(1)
        let next = Photo(id: "p\(uploads.count)", url: URL(string: "https://example.test/p\(uploads.count).jpg")!, position: list.count, width: 1200, height: 1500)
        uploads.append(jpeg)
        list.append(next)
        return list
    }

    func delete(_ photoId: String) async throws -> [Photo] {
        if !errors.isEmpty { throw errors.removeFirst() }
        list.removeAll { $0.id == photoId }
        list = list.enumerated().map { Photo(id: $1.id, url: $1.url, position: $0, width: $1.width, height: $1.height) }
        return list
    }

    func reorder(_ photoIds: [String]) async throws -> [Photo] {
        if !errors.isEmpty { throw errors.removeFirst() }
        guard Set(photoIds) == Set(list.map(\.id)), photoIds.count == list.count else {
            throw APIError(statusCode: 409, code: .photoOrderMismatch)
        }
        list = photoIds.enumerated().compactMap { index, id in
            list.first { $0.id == id }.map { Photo(id: $0.id, url: $0.url, position: index, width: $0.width, height: $0.height) }
        }
        return list
    }
}
