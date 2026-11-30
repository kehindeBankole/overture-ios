import SwiftUI

/// An insetGrouped-style card for use outside a `Form` (e.g. fields on a scrolling screen).
/// Rows are separated by an inset hairline. Corner radius follows the system: 26 pt on iOS 26+,
/// the classic insetGrouped radius on iOS 18–25.
struct InsetGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows.indices, id: \.self) { index in
                    rows[index]
                        .padding(.horizontal, Metrics.marginSide)
                        .frame(minHeight: Metrics.buttonHeight)
                    if index < rows.count - 1 {
                        Rectangle()
                            .fill(Palette.separator)
                            .frame(height: 0.5)
                            .padding(.leading, Metrics.marginSide)
                    }
                }
            }
        }
        .background(Palette.surface, in: .rect(cornerRadius: Self.cornerRadius))
    }

    private static var cornerRadius: CGFloat {
        if #available(iOS 26, *) { Metrics.radiusCell } else { 10 }
    }
}
