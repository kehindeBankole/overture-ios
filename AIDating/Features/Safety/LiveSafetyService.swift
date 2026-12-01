/// `people/{id}/block|report`, `me/blocked` and `report-reasons`. Uses the authorized client.
nonisolated struct LiveSafetyService: SafetyService {
    let client: APIClient

    func block(_ userId: String) async throws {
        let _: EmptyResponse = try await client.post("people/\(userId)/block")
    }

    func unblock(_ userId: String) async throws {
        let _: EmptyResponse = try await client.delete("people/\(userId)/block")
    }

    func report(_ userId: String, reason: String, details: String?, messageId: String?) async throws {
        let body = ReportBody(reason: reason, details: details, messageId: messageId)
        let _: EmptyResponse = try await client.post("people/\(userId)/report", body: body)
    }

    func fetchBlocked() async throws -> [BlockedPerson] {
        let list: BlockedList = try await client.get("me/blocked")
        return list.blocked
    }

    func fetchReportReasons() async throws -> [ReportReason] {
        let list: ReportReasonList = try await client.get("report-reasons")
        return list.reasons
    }
}

/// Nil fields are left out rather than sent as null, which the server would reject.
/// Blank details count as none.
nonisolated struct ReportBody: Encodable {
    let reason: String
    let details: String?
    let messageId: String?

    init(reason: String, details: String?, messageId: String?) {
        let trimmed = details?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.reason = reason
        self.details = trimmed?.isEmpty == false ? trimmed : nil
        self.messageId = messageId
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(reason, forKey: .reason)
        try container.encodeIfPresent(details, forKey: .details)
        try container.encodeIfPresent(messageId, forKey: .messageId)
    }

    private enum CodingKeys: String, CodingKey { case reason, details, messageId }
}
