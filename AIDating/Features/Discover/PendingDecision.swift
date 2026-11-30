/// A like or pass waiting to reach the server (optimistic UI, retry queue).
nonisolated struct PendingDecision: Hashable, Sendable {
    let person: PersonCard
    let decision: SwipeDecision
}
