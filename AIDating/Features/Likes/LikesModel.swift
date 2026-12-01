import Foundation
import Observation

/// Your likes: people I liked who haven't liked me back. Unlike is optimistic with
/// a 4 s Undo (which likes them again, and can make a match).
@Observable
final class LikesModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    private(set) var phase: Phase = .loading
    private(set) var likes: [LikedPerson] = []
    /// Everyone waiting, not just the loaded pages (the Matches row and the subtitle).
    private(set) var total = 0
    private var nextCursor: String?
    /// People just unliked, by user id. `true` once the server confirmed it. A refresh that
    /// started before the unlike reached the server still lists them, so its results are
    /// filtered until a refresh that started after the confirmation comes back.
    private var unliked: [String: Bool] = [:]
    private var isLoadingMore = false
    var hasMore: Bool { nextCursor != nil }
    /// The last unlike, for the Undo toast.
    private(set) var lastUnliked: LikedPerson?
    /// They liked back before the unlike landed: "You've already matched with {name}."
    var alreadyMatched: PersonCard?
    private(set) var errorMessage: String?

    /// A match happened (Undo re-like, or the unlike lost the race). Set by the owner.
    var onMatch: ((DiscoverMatch) -> Void)?
    /// Matches changed: refresh the Matches list. Set by the owner.
    var onMatchesChanged: (() -> Void)?

    private let service: any DiscoverService
    private let onSessionExpired: () -> Void

    init(service: any DiscoverService, onSessionExpired: @escaping () -> Void = {}) {
        self.service = service
        self.onSessionExpired = onSessionExpired
    }

    func refresh() async {
        if phase == .failed { phase = .loading }
        let confirmedBeforeFetch = Set(unliked.filter(\.value).keys)
        do {
            let page = try await service.fetchLikes(before: nil)
            let visible = page.likes.filter { unliked[$0.id] == nil }
            likes = visible
            total = max(0, page.total - (page.likes.count - visible.count))
            nextCursor = page.nextCursor
            phase = .ready
            unliked = unliked.filter { !confirmedBeforeFetch.contains($0.key) }
        } catch {
            if handleSessionExpiry(error) { return }
            if phase != .ready { phase = .failed }
        }
    }

    /// The next 30, appended (to the "Earlier" grid).
    func loadMore() async {
        guard let cursor = nextCursor, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        guard let page = try? await service.fetchLikes(before: cursor) else { return }
        let known = Set(likes.map(\.id))
        likes.append(contentsOf: page.likes.filter { !known.contains($0.id) && unliked[$0.id] == nil })
        total = page.total
        nextCursor = page.nextCursor
    }

    /// No confirm: the tile leaves at once and Undo is offered for 4 s.
    func unlike(_ item: LikedPerson) async {
        errorMessage = nil
        withdraw(item)
        lastUnliked = item
        unliked[item.id] = false
        do {
            try await service.unlike(item.person.userId)
            unliked[item.id] = true
        } catch let error as APIError where error.code == .alreadyMatched {
            unliked[item.id] = true
            // They liked back first: it's a match now, not a pending like.
            lastUnliked = nil
            alreadyMatched = item.person
            onMatchesChanged?()
        } catch let error as APIError where error.code == .notFound {
            // Already unliked elsewhere: the row is gone, nothing to undo.
            unliked[item.id] = true
            lastUnliked = nil
        } catch {
            if handleSessionExpiry(error) { return }
            unliked[item.id] = nil
            restore(item)
            lastUnliked = nil
            errorMessage = String(localized: "Couldn't unlike. Check your connection and try again.")
        }
    }

    /// Undo: like them again. If they liked back meanwhile, that's a match.
    func undoUnlike() async {
        guard let item = lastUnliked else { return }
        lastUnliked = nil
        unliked[item.id] = nil
        restore(item)
        do {
            let result = try await service.like(item.person.userId)
            if result.matched, let matchId = result.matchId {
                withdraw(item)
                onMatch?(DiscoverMatch(matchId: matchId, person: item.person))
                onMatchesChanged?()
            }
        } catch {
            if handleSessionExpiry(error) { return }
            withdraw(item)
            errorMessage = String(localized: "Couldn't undo. Try again.")
        }
    }

    func dismissUndo() {
        lastUnliked = nil
    }

    /// Blocked or reported: gone from Your likes, with nothing to undo.
    func removePerson(_ userId: String) {
        if let item = likes.first(where: { $0.id == userId }) { withdraw(item) }
        if lastUnliked?.id == userId { lastUnliked = nil }
    }

    // MARK: Helpers

    private func withdraw(_ item: LikedPerson) {
        guard likes.contains(item) else { return }
        likes.removeAll { $0.id == item.id }
        total = max(0, total - 1)
    }

    private func restore(_ item: LikedPerson) {
        guard !likes.contains(item) else { return }
        total += 1
        likes.append(item)
        likes.sort { $0.likedAt > $1.likedAt }
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
