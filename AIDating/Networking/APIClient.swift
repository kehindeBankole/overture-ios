import Foundation

/// Thin JSON client over URLSession. With a `sessionManager`, every request carries
/// `Authorization: Bearer …`; a 401 triggers one refresh and one retry.
nonisolated struct APIClient: Sendable {
    let baseURL: URL
    var session: URLSession = .shared
    var sessionManager: SessionManager?

    func get<Response: Decodable>(_ path: String) async throws -> Response {
        try await send(path: path, method: "GET", body: Optional<Data>.none)
    }

    func patch<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        try await send(path: path, method: "PATCH", body: JSONEncoder().encode(body))
    }

    func put<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        try await send(path: path, method: "PUT", body: JSONEncoder().encode(body))
    }

    func delete<Response: Decodable>(_ path: String) async throws -> Response {
        try await send(path: path, method: "DELETE", body: Optional<Data>.none)
    }

    /// `path` may carry a query ("discover/likes?limit=30"). `appending(path:)` alone would
    /// percent-encode the "?" into the path, so the query is split off and set separately.
    func url(for path: String) -> URL {
        let parts = path.split(separator: "?", maxSplits: 1).map(String.init)
        let base = baseURL.appending(path: parts[0])
        guard parts.count == 2, var components = URLComponents(url: base, resolvingAgainstBaseURL: false) else { return base }
        components.percentEncodedQuery = parts[1]
        return components.url ?? base
    }

    func post<Response: Decodable>(_ path: String) async throws -> Response {
        try await send(path: path, method: "POST", body: Optional<Data>.none)
    }

    func post<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        try await send(path: path, method: "POST", body: JSONEncoder().encode(body))
    }

    private func send<Response: Decodable>(path: String, method: String, body: Data?) async throws -> Response {
        let token = try await sessionManager?.validAccessToken()
        do {
            return try await perform(path: path, method: method, body: body, token: token)
        } catch let error as APIError where error.statusCode == 401 {
            guard let sessionManager, let token else { throw error }
            let fresh = try await sessionManager.refresh(rejecting: token)
            return try await perform(path: path, method: method, body: body, token: fresh.accessToken)
        }
    }

    private func perform<Response: Decodable>(path: String, method: String, body: Data?, token: String?) async throws -> Response {
        var request = URLRequest(url: url(for: path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw (try? JSONDecoder().decode(APIError.self, from: data)) ?? APIError(statusCode: status)
        }
        if data.isEmpty, let empty = EmptyResponse() as? Response {
            return empty // 204 No Content
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}
