import SwiftUI

/// The chat composer: a capsule field (surface, 1 pt separator stroke, radius 20) that grows
/// to 5 lines, with the 32 pt accent send circle inside on the right. Send hides while the text
/// is empty and scales in with text. Max 1000 characters; a counter shows past 900.
struct ChatComposer: View {
    @Binding var text: String
    let placeholder: String
    var focus: FocusState<Bool>.Binding
    let onSend: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var canSend: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            if text.count > ChatStore.counterThreshold {
                Text("\(text.count)/\(ChatStore.maxLength)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(text.count >= ChatStore.maxLength ? Palette.destructive : Palette.labelSecondary)
                    .padding(.trailing, Metrics.space16)
            }
            HStack(alignment: .bottom, spacing: 6) {
                TextField(placeholder, text: $text, axis: .vertical)
                    .lineLimit(1...5)
                    .focused(focus)
                    .foregroundStyle(Palette.labelPrimary)
                    .padding(.leading, 14)
                    .padding(.vertical, 9)
                    .onChange(of: text) { _, new in
                        if new.count > ChatStore.maxLength { text = String(new.prefix(ChatStore.maxLength)) }
                    }
                if canSend {
                    Button(action: onSend) {
                        Image(systemName: "arrow.up")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Palette.onAccent)
                            .frame(width: 32, height: 32)
                            .background(Palette.accent, in: .circle)
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .padding(.bottom, 4)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
                    .accessibilityLabel("Send")
                }
            }
            .padding(.trailing, 4)
            .frame(minHeight: 40)
            .background(Palette.surface, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.separator, lineWidth: 1)
            }
            .animation(Motion.reduced(Motion.quick, reduceMotion), value: canSend)
        }
        .padding(.horizontal, Metrics.marginSide)
        .padding(.vertical, Metrics.space8)
    }
}
