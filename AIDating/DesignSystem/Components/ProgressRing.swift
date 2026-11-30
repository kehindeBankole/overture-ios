import SwiftUI

struct ProgressRing: View {
    let progress: Double
    var color: Color = .white
    var size: CGFloat = 44
    var lineWidth: CGFloat = 3

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.3), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.02, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(Motion.quick, value: progress)
        }
        .frame(width: size, height: size)
    }
}
