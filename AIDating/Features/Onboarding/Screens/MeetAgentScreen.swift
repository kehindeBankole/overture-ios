import SwiftUI

/// A trust moment: "It will" rows fade up first, then
/// "It will never", at a deliberately slow pace. "Turn on my agent" plays `.success`.
struct MeetAgentScreen: View {
    var context: EditingContext = .onboarding
    @Environment(OnboardingModel.self) private var model
    @State private var isVisible = false
    @State private var consentCount = 0

    private let will = AgentPromises.will
    private let never = AgentPromises.never

    var body: some View {
        Form {
            Section {
                ForEach(will.indices, id: \.self) { index in
                    StatementRow(kind: .will, text: will[index])
                        .listRowBackground(Palette.surface)
                        .fadeUp(isVisible: isVisible, index: index)
                }
            } header: {
                OnboardingSectionHeader(
                    title: "Meet your agent",
                    subtitle: "Here's exactly what it can and can't do.",
                    caption: "It will"
                )
            }

            Section {
                ForEach(never.indices, id: \.self) { index in
                    StatementRow(kind: .never, text: never[index])
                        .listRowBackground(Palette.surface)
                        .fadeUp(isVisible: isVisible, index: index, baseDelay: 0.3)
                }
            } header: {
                Text("It will never")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .textCase(nil)
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Pause or turn it off anytime in My Agent.")
                }
            }
        }
        .groupedFormStyle()
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: "Turn on my agent", isLoading: model.isSaving) {
                consentCount += 1
                Task { await model.turnOnAgent() }
            }
            SecondaryButton(title: "Not now") {
                Task { await model.declineAgent() }
            }
            .disabled(model.isSaving)
        }
        .sensoryFeedback(.success, trigger: consentCount)
        .onAppear { isVisible = true }
    }
}
