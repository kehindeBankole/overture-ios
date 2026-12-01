import Foundation
import Observation

/// Block, report and the Blocked people list. One instance for the signed-in app.
///
/// Blocking or reporting hides the person from every list at once (`onPersonRemoved`), so
/// nothing shows a "user unavailable" leftover while the server catches up.
@Observable
final class SafetyModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    /// The report picker's options, in the server's order. Empty until loaded.
    private(set) var reasons: [ReportReason] = []
    private(set) var reasonsFailed = false

    private(set) var blockedPhase: Phase = .loading
    private(set) var blocked: [BlockedPerson] = []
    /// The last unblock and where its row was, for Undo.
    private(set) var lastUnblocked: Unblocked?

    struct Unblocked: Equatable {
        let item: BlockedPerson
        let index: Int
    }
    private(set) var errorMessage: String?

    /// "Reported. You won't see Tunde again." Shown over the tabs for 4 s.
    private(set) var toast: String?
    private var toastTask: Task<Void, Never>?

    /// Hide this user id everywhere. Set by the owner.
    var onPersonRemoved: ((String) -> Void)?
    /// A block that looked done failed after all: show them again. Set by the owner.
    var onPersonRestored: ((String) -> Void)?
    /// Waits between block attempts. Tests pass zero.
    private let retryDelays: [Duration]

    private let service: any SafetyService
    private let onSessionExpired: () -> Void

    init(
        service: any SafetyService,
        onSessionExpired: @escaping () -> Void = {},
        retryDelays: [Duration] = [.milliseconds(500), .seconds(2)]
    ) {
        self.service = service
        self.onSessionExpired = onSessionExpired
        self.retryDelays = retryDelays
    }

    // MARK: Block and report

    func loadReasonsIfNeeded() async {
        guard reasons.isEmpty else { return }
        reasonsFailed = false
        do {
            reasons = try await service.fetchReportReasons()
        } catch {
            if handleSessionExpiry(error) { return }
            reasonsFailed = true
        }
    }

    /// Optimistic: they disappear now and the request runs behind. Block is idempotent, so a
    /// failure is retried; if it still fails they come back with a toast saying so.
    func blockAndHide(_ person: PersonCard) async {
        hide(person, toast: String(localized: "Blocked. You won't see \(person.displayName) again."))
        for delay in [Duration.zero] + retryDelays {
            if delay > .zero { try? await Task.sleep(for: delay) }
            if await block(person) { return }
            if let lastBlockError = lastBlockError as? APIError, lastBlockError.statusCode < 500 { break }
        }
        onPersonRestored?(person.userId)
        showToast(String(localized: "Couldn't block \(person.displayName). Check your connection and try again."))
    }

    private var lastBlockError: (any Error)?

    /// True when they're blocked (or already gone: 404).
    func block(_ person: PersonCard) async -> Bool {
        lastBlockError = nil
        do {
            try await service.block(person.userId)
            return true
        } catch let error as APIError where error.code == .notFound {
            return true
        } catch {
            lastBlockError = error
            _ = handleSessionExpiry(error)
            return false
        }
    }

    /// Throws on failure so the sheet can keep what was typed. A 404 means they're gone
    /// already, which is the outcome the report wanted, so it counts as done.
    func report(_ person: PersonCard, reason: String, details: String?, messageId: String?) async throws {
        do {
            try await service.report(person.userId, reason: reason, details: details, messageId: messageId)
        } catch let error as APIError where error.code == .notFound {
            return
        } catch {
            if handleSessionExpiry(error) { return }
            throw error
        }
    }

    /// After the screen has popped: remove them from every list and confirm with a toast.
    func hide(_ person: PersonCard, toast message: String) {
        onPersonRemoved?(person.userId)
        showToast(message)
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        toast = message
        toastTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { toast = nil }
        }
    }

    // MARK: Blocked people

    func loadBlocked() async {
        if blockedPhase == .failed { blockedPhase = .loading }
        do {
            blocked = try await service.fetchBlocked()
            blockedPhase = .ready
        } catch {
            if handleSessionExpiry(error) { return }
            if blockedPhase != .ready { blockedPhase = .failed }
        }
    }

    /// No confirm: the row leaves at once and Undo is offered for 4 s.
    func unblock(_ item: BlockedPerson) async {
        guard let index = blocked.firstIndex(of: item) else { return }
        errorMessage = nil
        blocked.remove(at: index)
        lastUnblocked = Unblocked(item: item, index: index)
        do {
            try await service.unblock(item.person.userId)
        } catch {
            if handleSessionExpiry(error) { return }
            restore(item, at: index)
            lastUnblocked = nil
            errorMessage = String(localized: "Couldn't unblock \(item.person.displayName). Try again.")
        }
    }

    /// Blocks again (never a report). The row goes back where it was, with its old date;
    /// the server's new date shows on the next load.
    func undoUnblock() async {
        guard let last = lastUnblocked else { return }
        let item = last.item, index = last.index
        lastUnblocked = nil
        restore(item, at: index)
        do {
            try await service.block(item.person.userId)
            onPersonRemoved?(item.person.userId)
        } catch {
            if handleSessionExpiry(error) { return }
            blocked.removeAll { $0.id == item.id }
            errorMessage = String(localized: "Couldn't undo. Try again.")
        }
    }

    func dismissUndo() {
        lastUnblocked = nil
    }

    // MARK: Helpers

    private func restore(_ item: BlockedPerson, at index: Int) {
        guard !blocked.contains(item) else { return }
        blocked.insert(item, at: min(index, blocked.count))
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
