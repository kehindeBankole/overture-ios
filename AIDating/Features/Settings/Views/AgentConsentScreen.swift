import SwiftUI

/// Switching to Agent from Settings when consent was never given (or was withdrawn): the same
/// promise as onboarding's Meet Your Agent. "Turn on my agent" records consent and Agent mode together.
struct AgentConsentScreen: View {
    let model: SettingsModel
    let onTurnedOn: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isVisible = false
    @State private var consentCount = 0

    var body: some View {
        Form {
            Section {
                ForEach(AgentPromises.will.indices, id: \.self) { index in
                    StatementRow(kind: .will, text: AgentPromises.will[index])
                        .listRowBackground(Palette.surface)
                        .fadeUp(isVisible: isVisible, index: index)
                }
            } header: {
                FormSectionHeader("It will")
            }
            Section {
                ForEach(AgentPromises.never.indices, id: \.self) { index in
                    StatementRow(kind: .never, text: AgentPromises.never[index])
                        .listRowBackground(Palette.surface)
                        .fadeUp(isVisible: isVisible, index: index, baseDelay: 0.3)
                }
            } header: {
                FormSectionHeader("It will never")
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Pause or turn it off anytime in My Agent.")
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Meet your agent")
        .navigationBarTitleDisplayMode(.large)
        .toolbarRole(.editor)
        .glassBackButton()
        .bottomActions {
            PrimaryButton(title: "Turn on my agent", isLoading: model.isSaving) {
                consentCount += 1
                Task { if await model.turnOnAgent() { onTurnedOn() } }
            }
            SecondaryButton(title: "Not now") { dismiss() }
                .disabled(model.isSaving)
        }
        .sensoryFeedback(.success, trigger: consentCount)
        .onAppear { isVisible = true }
    }
}
