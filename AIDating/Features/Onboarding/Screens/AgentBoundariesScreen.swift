import SwiftUI

/// Topics the agent may discuss, all off by default.
/// Done finishes onboarding; Skip keeps the defaults.
struct AgentBoundariesScreen: View {
    var context: EditingContext = .onboarding
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                ForEach(AgentTopic.allCases, id: \.self) { topic in
                    ToggleRow(title: topic.title, isOn: $model.sharedTopics[topic])
                        .listRowBackground(Palette.surface)
                }
            } header: {
                OnboardingSectionHeader(
                    title: "Set your boundaries",
                    subtitle: "Your agent stays inside these. Change them anytime.",
                    caption: "Your agent may talk about"
                )
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Your agent never shares your contact details, exact location or photos.")
                }
            }
        }
        .groupedFormStyle()
        .onboardingChrome()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip") { model.skipBoundaries() }
                    .tint(Palette.labelPrimary)
                    .glassToolbarButton()
                    .disabled(model.isSaving)
            }
        }
        .bottomActions {
            PrimaryButton(title: context == .onboarding ? "Done" : "Save", isLoading: model.isSaving) {
                Task { await model.submitBoundaries() }
            }
        }
    }
}
