import SwiftUI

/// Medium-detent sheet: editorial title, message, prominent confirm and plain cancel.
/// Present with `.sheet` + `.presentationDetents([.medium])` + `.sheetStyle()`.
struct ConfirmationSheet<Title: View>: View {
    @ViewBuilder let title: Title
    let message: Text
    let confirmTitle: LocalizedStringKey
    let cancelTitle: LocalizedStringKey
    var isConfirming = false
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: Metrics.space8) {
            title
                .font(.editorialTitle)
                .foregroundStyle(Palette.labelPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, Metrics.space32)
            message
                .font(.body)
                .foregroundStyle(Palette.labelSecondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: Metrics.space16)
            PrimaryButton(title: confirmTitle, isLoading: isConfirming, action: onConfirm)
            SecondaryButton(title: cancelTitle, action: onCancel)
        }
        .padding(.horizontal, Metrics.space24)
        .padding(.bottom, Metrics.space8)
    }
}
