/// Block, unblock and report. Live: `LiveSafetyService`. Test double: `MockSafetyService` (test target).
///
/// A block or report hides each person from the other everywhere (Discover, profile, Saved,
/// likes, notifications) and ends any match. The server sends `match.removed` for that.
nonisolated protocol SafetyService: Sendable {
    /// Idempotent. 400 for yourself, 404 if they don't exist.
    func block(_ userId: String) async throws
    /// Idempotent. They come back to Discover, but an ended match stays ended.
    func unblock(_ userId: String) async throws
    /// Also blocks, so don't call `block` as well. `messageId` must be a message they sent
    /// you, otherwise 400 VALIDATION_FAILED on the `messageId` field.
    func report(_ userId: String, reason: String, details: String?, messageId: String?) async throws
    /// Newest first.
    func fetchBlocked() async throws -> [BlockedPerson]
    /// The picker's options. Labels come from the server so they can change without a release.
    func fetchReportReasons() async throws -> [ReportReason]
}
