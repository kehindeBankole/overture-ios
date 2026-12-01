/// A reason in the report picker. `key` is what's sent back; it stays a string so a reason
/// added on the server shows up without an app update.
nonisolated struct ReportReason: Decodable, Identifiable, Hashable, Sendable {
    let key: String
    let label: String

    var id: String { key }
}

/// `GET /report-reasons`.
nonisolated struct ReportReasonList: Decodable, Sendable {
    let reasons: [ReportReason]
}
