import Foundation
import Observation

/// Discover feed. Decisions are optimistic: the card leaves at once and the request runs in the
/// background. A network failure goes to a retry queue; the card never comes back.
@Observable
final class DiscoverModel {
    enum Phase: Equatable {
        /// First fetch in flight.
        case loading
        case ready
        /// First fetch failed (network). Later page fetches fail quietly.
        case failed
    }

    private(set) var phase: Phase = .loading
    /// The current person first, then whoever waits behind.
    private(set) var cards: [PersonCard] = []
    /// Set on a mutual like; the view shows "It's a match" while it's non-nil.
    var match: DiscoverMatch?
    /// Decisions that hit a network failure, oldest first. Retried in the background.
    private(set) var retryQueue: [PendingDecision] = []

    var current: PersonCard? { cards.first }
    var upNext: PersonCard? { cards.dropFirst().first }

    /// A save landed: Saved should refresh. Set by the owner (Saved lives in another model).
    var onSaved: ((PersonCard) -> Void)?
    /// The server said Saved is full (409): the person is back on top; show the alert.
    var onSavedFull: (() -> Void)?

    /// People you passed who could come back ("See people you passed" in the empty state).
    private(set) var passedCount = 0
    private(set) var isResettingPasses = false
    private(set) var resetError: String?

    /// Fetch the next page when this many cards or fewer are left.
    static let refillThreshold = 3

    private let service: any DiscoverService
    private let onOnboardingIncomplete: () -> Void
    private let onSessionExpired: () -> Void
    private let retryDelay: (Int) -> Duration
    /// Everyone decided this session, so a page fetched before a decision landed can't
    /// bring them back.
    private var decidedIDs: Set<String> = []
    /// The passes among them, which "See people you passed" can bring back.
    private var passedIDs: Set<String> = []
    private var isFetching = false
    private var hasStarted = false
    private var retryTask: Task<Void, Never>?

    init(
        service: any DiscoverService,
        onOnboardingIncomplete: @escaping () -> Void = {},
        onSessionExpired: @escaping () -> Void = {},
        retryDelay: @escaping (Int) -> Duration = DiscoverModel.backoff
    ) {
        self.service = service
        self.onOnboardingIncomplete = onOnboardingIncomplete
        self.onSessionExpired = onSessionExpired
        self.retryDelay = retryDelay
    }

    /// 2 s, 4 s, 8 s … capped at 30 s.
    nonisolated static func backoff(attempt: Int) -> Duration {
        .seconds(min(30, 1 << min(attempt + 1, 5)))
    }

    // MARK: Feed

    /// First appearance only; later appearances keep the feed where it was.
    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        await load()
    }

    /// First load, or "Try again" after a failure.
    func load() async {
        phase = .loading
        do {
            cards = try await fetch()
            phase = .ready
        } catch {
            if handleAccessError(error) { return }
            phase = .failed
        }
    }

    /// Empty state "Check again": people may have joined since.
    func reload() async {
        guard !isFetching else { return }
        await load()
    }

    // MARK: Decisions

    /// Like, pass or save the current person. Returns at once; the request runs in the background.
    func decide(_ decision: SwipeDecision) {
        guard let person = current else { return }
        cards.removeFirst()
        decidedIDs.insert(person.userId)
        if decision == .pass {
            passedIDs.insert(person.userId)
            // Count it now: the server's count only arrives with the next page, which may have
            // been fetched before this pass landed (the empty state would then hide
            // "See people you passed").
            passedCount += 1
        }
        let pending = PendingDecision(person: person, decision: decision)
        Task {
            await send(pending)
            // Out of people: once this decision has landed, ask again for new people and the
            // true passed count.
            if cards.isEmpty { await fetchMore() }
        }
        if cards.count <= Self.refillThreshold {
            Task { await fetchMore() }
        }
    }

    /// Sends one decision. True when it is settled (success, or the person is gone).
    @discardableResult
    private func send(_ pending: PendingDecision) async -> Bool {
        do {
            switch pending.decision {
            case .like:
                let result = try await service.like(pending.person.userId)
                if result.matched, let matchId = result.matchId {
                    match = DiscoverMatch(matchId: matchId, person: pending.person)
                }
            case .pass:
                try await service.pass(pending.person.userId)
            case .save:
                try await service.save(pending.person.userId)
                onSaved?(pending.person)
            }
            return true
        } catch let error as APIError where error.code == .savedLimitReached {
            // Saved is full: nothing was saved, so the person comes back on top.
            putBack(pending.person)
            onSavedFull?()
            return true
        } catch {
            if handleAccessError(error) { return true }
            if Self.isRetryable(error) {
                enqueue(pending)
                return false
            }
            // 404 NOT_FOUND (deleted, changed country) or another client error: drop silently.
            return true
        }
    }

    /// Returns someone to the top of the deck (a save the server refused).
    func putBack(_ person: PersonCard) {
        decidedIDs.remove(person.userId)
        cards.removeAll { $0.userId == person.userId }
        cards.insert(person, at: 0)
    }

    /// Blocked or reported: off the deck, and kept off if a page that was already on its way lists them.
    func removePerson(_ userId: String) {
        decidedIDs.insert(userId)
        if let index = cards.firstIndex(where: { $0.userId == userId }) {
            hiddenCards[userId] = (cards[index], index)
            cards.remove(at: index)
        }
    }

    /// The block didn't go through: back where they were, if they were on the deck at all.
    func restorePerson(_ userId: String) {
        decidedIDs.remove(userId)
        guard let (card, index) = hiddenCards.removeValue(forKey: userId),
              !cards.contains(where: { $0.userId == userId }) else { return }
        cards.insert(card, at: min(index, cards.count))
    }

    private var hiddenCards: [String: (card: PersonCard, index: Int)] = [:]

    // MARK: Paging

    private func fetchMore() async {
        guard !isFetching else { return }
        do {
            let page = try await fetch()
            let known = Set(cards.map(\.userId))
            cards.append(contentsOf: page.filter { !known.contains($0.userId) })
        } catch {
            _ = handleAccessError(error)
            // Otherwise quiet: the next decision tries again.
        }
    }

    private func fetch() async throws -> [PersonCard] {
        isFetching = true
        defer { isFetching = false }
        let feed = try await service.fetchFeed()
        passedCount = feed.passedCount
        return feed.cards.filter { !decidedIDs.contains($0.userId) }
    }

    // MARK: Look again

    /// "See people you passed": passes come back and the first page shows straight from the
    /// response. True on success.
    func lookAgain() async -> Bool {
        guard !isResettingPasses else { return false }
        resetError = nil
        isResettingPasses = true
        defer { isResettingPasses = false }
        do {
            let feed = try await service.resetPasses()
            // Passed people may come back now; likes, saves and matches never do (server).
            decidedIDs.subtract(passedIDs)
            passedIDs.removeAll()
            passedCount = feed.passedCount
            cards = feed.cards.filter { !decidedIDs.contains($0.userId) }
            return true
        } catch {
            if handleAccessError(error) { return false }
            resetError = String(localized: "Couldn't load people. Try again.")
            return false
        }
    }

    // MARK: Retry queue

    private func enqueue(_ pending: PendingDecision) {
        if !retryQueue.contains(pending) { retryQueue.append(pending) }
        guard retryTask == nil else { return }
        retryTask = Task { await drainRetryQueue() }
    }

    /// Retries the oldest decision with backoff until the queue is empty.
    private func drainRetryQueue() async {
        var attempt = 0
        while let next = retryQueue.first {
            try? await Task.sleep(for: retryDelay(attempt))
            retryQueue.removeFirst()
            if await send(next) {
                attempt = 0
            } else {
                // send re-enqueued it at the back; keep the order stable by moving it first.
                if let index = retryQueue.lastIndex(of: next) {
                    retryQueue.remove(at: index)
                    retryQueue.insert(next, at: 0)
                }
                attempt += 1
            }
        }
        retryTask = nil
    }

    // MARK: Errors

    /// Handles errors that leave Discover. True when handled.
    private func handleAccessError(_ error: any Error) -> Bool {
        guard let error = error as? APIError else { return false }
        switch error.code {
        case .onboardingIncomplete:
            onOnboardingIncomplete()
            return true
        case .unauthorized:
            onSessionExpired()
            return true
        default:
            return false
        }
    }

    /// Network failures and server errors are worth retrying; 4xx answers are final.
    nonisolated static func isRetryable(_ error: any Error) -> Bool {
        if error is URLError { return true }
        guard let error = error as? APIError else { return false }
        return error.statusCode >= 500 || error.statusCode == 0
    }
}
