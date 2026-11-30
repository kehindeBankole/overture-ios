import SwiftUI

/// Above the composer while replying: "Replying to {name}", a one-line quote and an xmark.
struct ReplyComposerBar: View {
    let name: String
    let text: String
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: Metrics.space8) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Palette.accent)
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 2) {
                Text("Replying to \(name)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.labelPrimary)
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Cancel reply", systemImage: "xmark", action: onCancel)
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.labelSecondary)
                .frame(width: Metrics.minHit, height: Metrics.minHit)
                .contentShape(.rect)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, Metrics.marginSide + 4)
        .padding(.trailing, Metrics.marginSide - 8)
        .padding(.top, Metrics.space8)
    }
}
