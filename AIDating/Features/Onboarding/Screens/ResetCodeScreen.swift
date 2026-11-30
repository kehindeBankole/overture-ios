import SwiftUI

/// Forgot password, code step. The 6th digit submits
/// automatically; "Continue" is the accessible fallback. After 5 wrong tries the code is dead:
/// the keyboard closes and "Send a new code" replaces Continue, behind the 60 s server limit.
struct ResetCodeScreen: View {
    @Environment(OnboardingModel.self) private var model
    @State private var canResend = false
    @State private var resendCount = 0

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space8) {
                OnboardingHeader(
                    title: "Check your email",
                    subtitle: "Enter the 6-digit code we sent to \(model.trimmedEmail)."
                )
                .padding(.bottom, Metrics.space24)

                OneTimeCodeField(
                    code: $model.resetCode,
                    isError: model.errorMessage != nil || model.isResetCodeLocked,
                    isLocked: model.isResetCodeLocked
                ) {
                    Task { await model.verifyResetCode() }
                }
                .shakeOnError(trigger: model.errorCount)
                .onChange(of: model.resetCode) { _, newValue in
                    if !newValue.isEmpty, !model.isResetCodeLocked { model.clearError() }
                }

                footnote
                    .font(.footnote)
                    .padding(.horizontal, Metrics.marginSide)
                    .animation(Motion.quick, value: model.errorMessage)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, 30) // title at y 146
        }
        .background(Palette.background)
        .authChrome()
        .bottomActions {
            if model.isResetCodeLocked {
                PrimaryButton(title: sendNewCodeTitle, isLoading: model.isSaving, action: resend)
                    .disabled(!canResend)
            } else {
                PrimaryButton(title: "Continue", isLoading: model.isSaving) {
                    Task { await model.verifyResetCode() }
                }
                .disabled(!model.isResetCodeComplete)
                SecondaryButton(title: "Resend code", action: resend)
                    .disabled(!canResend || model.isSaving)
            }
        }
        .sensoryFeedback(.selection, trigger: resendCount)
        .task(id: model.resendAvailableAt) {
            canResend = false
            let wait = model.resendAvailableAt.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            if !Task.isCancelled { canResend = true }
        }
    }

    /// "Send a new code" plus a live countdown while the server's one-per-minute limit applies.
    private var sendNewCodeTitle: LocalizedStringKey {
        canResend
            ? "Send a new code"
            : "Send a new code in \(Text(timerInterval: Date.now...model.resendAvailableAt, countsDown: true))"
    }

    @ViewBuilder
    private var footnote: some View {
        if let error = model.errorMessage {
            Text(error)
                .foregroundStyle(Palette.destructive)
                .transition(.opacity)
        } else if canResend {
            Text("The code works for 15 minutes. Didn't get it? Check your spam folder.")
                .foregroundStyle(Palette.labelSecondary)
        } else {
            Text("The code works for 15 minutes. Didn't get it? Check your spam folder. You can resend in \(Text(timerInterval: Date.now...model.resendAvailableAt, countsDown: true)).")
                .foregroundStyle(Palette.labelSecondary)
        }
    }

    private func resend() {
        resendCount += 1
        Task { await model.resendResetCode() }
    }
}
