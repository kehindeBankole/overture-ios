import Foundation
import Observation

/// Saved list. Private: the other person is never told. Like/Pass from here replace the
/// save; Remove sends them back to the feed (with Undo for 4 s).
@Observable
final class SavedModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    private(set) var phase: Phase = .loading
    private(set) var saved: [SavedPerson] = []
    private(set) var limit = 50
    /// The last removal, for the Undo toast.
    private(set) var lastRemoved: SavedPerson?
    private(set) var errorMessage: String?

    var isFull: Bool { saved.count >= limit }

    /// A like from Saved matched: show "It's a match". Set by the owner.
    var onMatch: ((DiscoverMatch) -> Void)?

    private let service: any DiscoverService
    private let onSessionExpired: () -> Void

    init(service: any DiscoverService, onSessionExpired: @escaping () -> Void = {}) {
        self.service = service
        self.onSessionExpired = onSessionExpired
    }

    func refresh() async {
        if phase == .failed { phase = .loading }
        do {
            let list = try await service.fetchSaved()
            saved = list.saved
            limit = list.limit
            phase = .ready
        } catch {
            if handleSessionExpiry(error) { return }
            if phase != .ready { phase = .failed }
        }
    }

    /// Discover saved someone: count them now (the list refreshes in the background).
    func noteSaved(_ person: PersonCard) {
        if !saved.contains(where: { $0.id == person.userId }) {
            saved.insert(SavedPerson(savedAt: .now, person: person), at: 0)
        }
        Task { await refresh() }
    }

    // MARK: Actions

    /// Like or pass from Saved. Optimistic: the tile leaves at once.
    func decide(_ decision: SwipeDecision, for item: SavedPerson) async {
        guard decision != .save else { return }
        errorMessage = nil
        withdraw(item)
        do {
            if decision == .like {
                let result = try await service.like(item.person.userId)
                if result.matched, let matchId = result.matchId {
                    onMatch?(DiscoverMatch(matchId: matchId, person: item.person))
                }
            } else {
                try await service.pass(item.person.userId)
            }
        } catch let error as APIError where error.code == .notFound {
            // No longer available: already gone from the list, nothing to undo.
        } catch {
            if handleSessionExpiry(error) { return }
            restore(item)
            errorMessage = "Something went wrong. Check your connection and try again."
        }
    }

    /// Remove from saved: back to the feed, with Undo.
    func remove(_ item: SavedPerson) async {
        errorMessage = nil
        withdraw(item)
        lastRemoved = item
        do {
            try await service.unsave(item.person.userId)
        } catch {
            if handleSessionExpiry(error) { return }
            restore(item)
            lastRemoved = nil
            errorMessage = "Couldn't remove them. Check your connection and try again."
        }
    }

    /// Undo a removal: save them again.
    func undoRemove() async {
        guard let item = lastRemoved else { return }
        lastRemoved = nil
        restore(item)
        do {
            try await service.save(item.person.userId)
        } catch {
            if handleSessionExpiry(error) { return }
            withdraw(item)
            errorMessage = "Couldn't put them back. Try again."
        }
    }

    func dismissUndo() {
        lastRemoved = nil
    }

    /// Blocked or reported: gone from Saved, with nothing to undo.
    func removePerson(_ userId: String) {
        saved.removeAll { $0.id == userId }
        if lastRemoved?.id == userId { lastRemoved = nil }
    }

    // MARK: Helpers

    private func withdraw(_ item: SavedPerson) {
        saved.removeAll { $0.id == item.id }
    }

    private func restore(_ item: SavedPerson) {
        guard !saved.contains(item) else { return }
        saved.append(item)
        saved.sort { $0.savedAt > $1.savedAt }
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
