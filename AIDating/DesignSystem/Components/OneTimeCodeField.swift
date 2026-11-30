import SwiftUI

/// One hidden TextField (`.oneTimeCode`, `.numberPad`) drawn
/// as boxes, so iOS can offer the code from Mail and paste fills every box at once.
/// Calls `onComplete` when the last digit lands.
struct OneTimeCodeField: View {
    @Binding var code: String
    var length = 6
    var isError = false
    /// Locked (e.g. too many tries): boxes keep their state and the keyboard closes.
    var isLocked = false
    let onComplete: () -> Void

    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            TextField("", text: $code)
                .textContentType(.oneTimeCode)
                .keyboardType(.numberPad)
                .focused($isFocused)
                // Fills the row so a tap anywhere on the boxes focuses it.
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(.clear)
                .tint(.clear)
                .accessibilityLabel("Verification code")
                .onChange(of: code) { _, newValue in
                    let digits = String(newValue.filter(\.isNumber).prefix(length))
                    if digits != newValue { code = digits }
                    if digits.count == length { onComplete() }
                }

            HStack(spacing: Metrics.space8) {
                ForEach(0..<length, id: \.self) { index in
                    box(at: index)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .frame(height: 64)
        .disabled(isLocked)
        .onAppear { isFocused = !isLocked }
        .onChange(of: isError) { _, newValue in
            if newValue, !isLocked { isFocused = true }
        }
        .onChange(of: isLocked) { _, locked in
            isFocused = !locked
        }
    }

    private func box(at index: Int) -> some View {
        let digits = Array(code)
        let isActive = isFocused && index == min(digits.count, length - 1) && digits.count < length
        return ZStack {
            if index < digits.count {
                Text(String(digits[index]))
                    .font(.title)
                    .foregroundStyle(isError ? Palette.destructive : Palette.labelPrimary)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            } else if isActive {
                Capsule()
                    .fill(Palette.accent)
                    .frame(width: 2, height: 28)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 64)
        .background(Palette.surface, in: .rect(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(strokeColor(isActive: isActive), lineWidth: isActive || isError ? 2 : 1)
        }
        .animation(Motion.quick, value: code)
    }

    private func strokeColor(isActive: Bool) -> Color {
        if isError { return Palette.destructive }
        return isActive ? Palette.accent : Palette.separator
    }
}
