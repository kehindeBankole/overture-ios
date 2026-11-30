import Foundation

extension APIClient {
    /// `POST` one file as `multipart/form-data`, reporting upload progress (0…1).
    /// Same auth as JSON requests: Bearer token, and one refresh + retry on 401.
    func upload<Response: Decodable>(
        _ path: String,
        file: MultipartFile,
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> Response {
        let token = try await sessionManager?.validAccessToken()
        do {
            return try await performUpload(path: path, file: file, token: token, progress: progress)
        } catch let error as APIError where error.statusCode == 401 {
            guard let sessionManager, let token else { throw error }
            let fresh = try await sessionManager.refresh(rejecting: token)
            return try await performUpload(path: path, file: file, token: fresh.accessToken, progress: progress)
        }
    }

    private func performUpload<Response: Decodable>(
        path: String,
        file: MultipartFile,
        token: String?,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> Response {
        let (body, contentType) = file.encoded()
        var request = URLRequest(url: url(for: path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let delegate = UploadProgressDelegate(onProgress: progress)
        let (data, response) = try await session.upload(for: request, from: body, delegate: delegate)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw (try? JSONDecoder().decode(APIError.self, from: data)) ?? APIError(statusCode: status)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}
