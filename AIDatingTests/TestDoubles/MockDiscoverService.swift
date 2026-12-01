import Foundation
@testable import AIDating

/// In-memory Discover API. Each `fetchFeed` returns the next page (the last one repeats).
/// Queue errors with `failNext` to simulate network or server failures.
actor MockDiscoverService: DiscoverService {
    private var pages: [[PersonCard]]
    private var likeResults: [String: LikeResult]
    private var queuedErrors: [String: [any Error]] = [:]
    private var fetchErrors: [any Error] = []
    private(set) var sent: [PendingDecisionRecord] = []
    private(set) var fetchCount = 0

    struct PendingDecisionRecord: Equatable {
        let userId: String
        let decision: SwipeDecision
    }

    init(pages: [[PersonCard]], likeResults: [String: LikeResult] = [:]) {
        self.pages = pages
        self.likeResults = likeResults
    }

    /// The next like/pass for `userId` throws `error` (one per call, in order).
    func failNext(_ userId: String, with errors: any Error...) {
        queuedErrors[userId, default: []].append(contentsOf: errors)
    }

    func failNextFetch(with error: any Error) {
        fetchErrors.append(error)
    }

    var passedCount = 0
    private var resetPage: [PersonCard] = []
    private var resetError: (any Error)?

    func setPassed(_ count: Int, resetPage: [PersonCard] = [], resetError: (any Error)? = nil) {
        passedCount = count
        self.resetPage = resetPage
        self.resetError = resetError
    }

    func fetchFeed() async throws -> DiscoverFeed {
        fetchCount += 1
        if !fetchErrors.isEmpty { throw fetchErrors.removeFirst() }
        guard !pages.isEmpty else { return DiscoverFeed(cards: [], passedCount: passedCount) }
        let page = pages.count > 1 ? pages.removeFirst() : pages[0]
        return DiscoverFeed(cards: page, passedCount: passedCount)
    }

    private(set) var likesList: [LikedPerson] = []
    private(set) var unliked: [String] = []

    func setLikes(_ list: [LikedPerson]) {
        likesList = list
    }

    private var holdsNextLikesFetch = false
    private var likesFetchGate: CheckedContinuation<Void, Never>?
    var isHoldingLikesFetch: Bool { likesFetchGate != nil }

    /// The next `fetchLikes` reads the list, then waits for `releaseLikesFetch()` before it
    /// returns, like a slow request that started before a change.
    func holdNextLikesFetch() {
        holdsNextLikesFetch = true
    }

    func releaseLikesFetch() {
        likesFetchGate?.resume()
        likesFetchGate = nil
    }

    func fetchLikes(before cursor: String?) async throws -> LikesPage {
        let snapshot = likesList
        if holdsNextLikesFetch {
            holdsNextLikesFetch = false
            await withCheckedContinuation { likesFetchGate = $0 }
        }
        return LikesPage(total: snapshot.count, likes: snapshot)
    }

    func unlike(_ userId: String) async throws {
        try throwQueued(userId)
        unliked.append(userId)
        likesList.removeAll { $0.person.userId == userId }
    }

    func resetPasses() async throws -> DiscoverFeed {
        if let resetError { throw resetError }
        passedCount = 0
        return DiscoverFeed(cards: resetPage, passedCount: 0)
    }

    func like(_ userId: String) async throws -> LikeResult {
        try throwQueued(userId)
        sent.append(.init(userId: userId, decision: .like))
        savedList.removeAll { $0.person.userId == userId }
        return likeResults[userId] ?? LikeResult(matched: false)
    }

    func pass(_ userId: String) async throws {
        try throwQueued(userId)
        sent.append(.init(userId: userId, decision: .pass))
        savedList.removeAll { $0.person.userId == userId }
    }

    private(set) var savedList: [SavedPerson] = []
    private(set) var unsaved: [String] = []
    var savedLimit = 50

    func setSaved(_ list: [SavedPerson], limit: Int = 50) {
        savedList = list
        savedLimit = limit
    }

    func save(_ userId: String) async throws {
        try throwQueued(userId)
        sent.append(.init(userId: userId, decision: .save))
    }

    func unsave(_ userId: String) async throws {
        try throwQueued(userId)
        unsaved.append(userId)
        savedList.removeAll { $0.person.userId == userId }
    }

    func fetchSaved() async throws -> SavedList {
        SavedList(limit: savedLimit, saved: savedList)
    }

    private func throwQueued(_ userId: String) throws {
        if var errors = queuedErrors[userId], !errors.isEmpty {
            let error = errors.removeFirst()
            queuedErrors[userId] = errors
            throw error
        }
    }
}

nonisolated extension PersonCard {
    static func stub(_ id: String, name: String = "Bo", age: Int = 31, gender: Gender? = .man, bio: String? = nil) -> PersonCard {
        PersonCard(userId: id, displayName: name, age: age, gender: gender, bio: bio, photoUrl: nil)
    }
}
