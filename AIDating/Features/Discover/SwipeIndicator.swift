/// What the glass circle on the photo shows while dragging, and how strongly (0…1).
nonisolated struct SwipeIndicator: Equatable, Sendable {
    let decision: SwipeDecision
    let opacity: Double
}
