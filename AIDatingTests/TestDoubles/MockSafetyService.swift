import Foundation
@testable import AIDating

/// In-memory safety API. Records every call; `failNext` makes the next call throw.
actor MockSafetyService: SafetyService {
    struct Report: Equatable {
        let userId: String
        let reason: String
        let details: String?
        let messageId: String?
    }

    private(set) var blockedIds: [String] = []
    private(set) var unblockedIds: [String] = []
    private(set) var reports: [Report] = []
    var blockedList: [BlockedPerson] = []
    var reasons: [ReportReason] = [
        ReportReason(key: "fake_profile", label: "Fake profile or catfishing"),
        ReportReason(key: "other", label: "Something else"),
    ]
    private var nextError: (any Error)?
    private var alwaysError: (any Error)?

    func failNext(with error: any Error) {
        nextError = error
    }

    func failAlways(with error: any Error) {
        alwaysError = error
    }

    func setBlocked(_ list: [BlockedPerson]) {
        blockedList = list
    }

    func block(_ userId: String) async throws {
        try throwQueued()
        blockedIds.append(userId)
    }

    func unblock(_ userId: String) async throws {
        try throwQueued()
        unblockedIds.append(userId)
        blockedList.removeAll { $0.id == userId }
    }

    func report(_ userId: String, reason: String, details: String?, messageId: String?) async throws {
        try throwQueued()
        reports.append(Report(userId: userId, reason: reason, details: details, messageId: messageId))
    }

    func fetchBlocked() async throws -> [BlockedPerson] {
        try throwQueued()
        return blockedList
    }

    func fetchReportReasons() async throws -> [ReportReason] {
        try throwQueued()
        return reasons
    }

    private func throwQueued() throws {
        if let alwaysError { throw alwaysError }
        if let error = nextError {
            nextError = nil
            throw error
        }
    }
}
