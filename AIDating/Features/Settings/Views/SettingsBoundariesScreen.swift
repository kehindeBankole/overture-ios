import SwiftUI

/// Agent boundaries from Settings: the same topics as onboarding, saved with Save (disabled until
/// something changes).
struct SettingsBoundariesScreen: View {
    let model: SettingsModel

    @Environment(\.dismiss) private var dismiss
    @State private var topics = AgentTopicSelection()
    @State private var original = AgentTopicSelection()

    var body: some View {
        Form {
            Section {
                ForEach(AgentTopic.allCases, id: \.self) { topic in
                    ToggleRow(title: topic.title, isOn: $topics[topic])
                        .listRowBackground(Palette.surface)
                }
            } header: {
                FormSectionHeader("Your agent may talk about")
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Your agent never shares your contact details, exact location or photos.")
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Agent boundaries")
        .navigationBarTitleDisplayMode(.large)
        .toolbarRole(.editor)
        .glassBackButton()
        .bottomActions {
            PrimaryButton(title: "Save", isLoading: model.isSaving) {
                Task { if await model.saveTopics(topics) { dismiss() } }
            }
            .disabled(topics == original)
        }
        .onAppear {
            model.clearError()
            topics = model.sharedTopics
            original = model.sharedTopics
        }
    }
}
