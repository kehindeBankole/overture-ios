import SwiftUI

/// The chat bubble: an 18 pt rounded rect plus, when `hasTail`, the iMessage curl at the
/// bottom-outer corner (11 × 18), drawn as one shape. The outer 5 pt is always kept for
/// the tail so tailed and plain bubbles line up.
nonisolated struct BubbleShape: Shape {
    static let tailInset: CGFloat = 5

    let isMine: Bool
    let hasTail: Bool

    func path(in rect: CGRect) -> Path {
        let body = CGRect(x: rect.minX, y: rect.minY, width: rect.width - Self.tailInset, height: rect.height)
        let radius = min(18, body.height / 2)
        var path = Path(roundedRect: body, cornerRadius: radius, style: .continuous)
        if hasTail {
            let edge = body.maxX
            let maxY = rect.maxY
            var tail = Path()
            tail.move(to: CGPoint(x: edge, y: maxY - 18))
            tail.addCurve(
                to: CGPoint(x: rect.maxX, y: maxY),
                control1: CGPoint(x: edge, y: maxY - 6),
                control2: CGPoint(x: rect.maxX - 1, y: maxY - 0.5)
            )
            tail.addCurve(
                to: CGPoint(x: edge - 11, y: maxY - 3),
                control1: CGPoint(x: rect.maxX - 5, y: maxY + 0.5),
                control2: CGPoint(x: edge - 6, y: maxY - 0.5)
            )
            tail.addLine(to: CGPoint(x: edge - 11, y: maxY - 18))
            tail.closeSubpath()
            path = path.union(tail)
        }
        guard !isMine else { return path }
        // Theirs: the same shape mirrored, tail on the left.
        return path.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: rect.minX + rect.maxX, ty: 0))
    }
}
