import Foundation

/// Error body: `{ statusCode, code, message, fields?: [{ path, message }] }`.
nonisolated struct APIError: Error, Decodable, Sendable, Equatable {
    let statusCode: Int
    let message: String
    let fields: [APIFieldError]
    private let rawCode: APIErrorCode?

    /// `code` when present, otherwise derived from `statusCode`.
    var code: APIErrorCode { rawCode ?? APIErrorCode(statusCode: statusCode) }

    init(statusCode: Int, code: APIErrorCode? = nil, message: String = "", fields: [APIFieldError] = []) {
        self.statusCode = statusCode
        self.rawCode = code
        self.message = message
        self.fields = fields
    }

    /// 429: the server's text ("Too many attempts. Wait a minute and try again."), or the same
    /// words if the body had none.
    var rateLimitMessage: String? {
        guard code == .tooManyRequests else { return nil }
        return message.isEmpty ? String(localized: "Too many attempts. Wait a minute and try again.") : message
    }

    /// User-facing field messages whose path is `field` or nested under it (`interestedIn.1`).
    func messages(for field: String) -> [String] {
        fields
            .filter { $0.path == field || $0.path.hasPrefix(field + ".") || $0.path.hasPrefix(field + "[") }
            .map(\.message)
    }

    private enum CodingKeys: String, CodingKey {
        case statusCode, code, message, fields
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        statusCode = try container.decode(Int.self, forKey: .statusCode)
        rawCode = try container.decodeIfPresent(APIErrorCode.self, forKey: .code)
        message = (try? container.decodeIfPresent(String.self, forKey: .message)) ?? ""
        fields = (try? container.decodeIfPresent([APIFieldError].self, forKey: .fields)) ?? []
    }
}
