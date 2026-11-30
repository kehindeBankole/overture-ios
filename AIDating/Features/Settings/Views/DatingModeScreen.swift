import SwiftUI

/// Dating Mode. The checkmark moves at once (`motion.quick`, `.selection`).
/// Leaving Agent asks first; choosing Agent without consent opens the consent screen.
struct DatingModeScreen: View {
    let model: SettingsModel

    @State private var selection: DatingMode?
    @State private var isConfirmingLeave = false
    @State private var pendingMode: DatingMode?
    @State private var isAskingConsent = false
    @State private var leaveConfirmations = 0

    var body: some View {
        Form {
            Section {
                ForEach(DatingMode.allCases, id: \.self) { mode in
                    OptionRow(
                        systemImage: mode.systemImage,
                        title: mode.title,
                        detail: mode.detail,
                        isSelected: (selection ?? model.mode) == mode
                    ) {
                        choose(mode)
                    }
                    .listRowBackground(Palette.surface)
                    .disabled(model.isSaving)
                }
            } header: {
                Text("Change how you meet people anytime.")
                    .font(.body)
                    .foregroundStyle(Palette.labelSecondary)
                    .textCase(nil)
                    .padding(.bottom, Metrics.space8)
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Your profile, matches and chats stay. If you leave Agent Mode, your agent stops and its ongoing conversations end. You'll be asked to confirm.")
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Dating mode")
        .navigationBarTitleDisplayMode(.large)
        .toolbarRole(.editor)
        .glassBackButton()
        .animation(Motion.quick, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
        .sensoryFeedback(.impact(weight: .medium), trigger: leaveConfirmations)
        .onAppear { model.clearError() }
        .alert("Leave Agent Mode?", isPresented: $isConfirmingLeave) {
            Button("Cancel", role: .cancel) { pendingMode = nil }
            Button("Leave", role: .destructive) {
                leaveConfirmations += 1
                if let pendingMode { apply(pendingMode) }
            }
        } message: {
            Text("Your agent will stop and its ongoing conversations will end. Your matches and chats stay.")
        }
        .navigationDestination(isPresented: $isAskingConsent) {
            AgentConsentScreen(model: model) {
                selection = .agent
                isAskingConsent = false
            }
        }
    }

    private func choose(_ mode: DatingMode) {
        let current = selection ?? model.mode
        guard mode != current else { return }
        if current == .agent {
            pendingMode = mode
            isConfirmingLeave = true
        } else {
            apply(mode)
        }
    }

    private func apply(_ mode: DatingMode) {
        let previous = selection ?? model.mode
        selection = mode
        Task {
            switch await model.changeMode(to: mode) {
            case .saved:
                break
            case .needsConsent:
                selection = previous
                isAskingConsent = true
            case .failed:
                selection = previous
            }
        }
    }
}
