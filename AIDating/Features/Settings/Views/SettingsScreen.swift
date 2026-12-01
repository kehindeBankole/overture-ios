import SwiftUI

/// Settings, pushed from the Profile gear. Notifications settings are left out until
/// their backend exists.
struct SettingsScreen: View {
    let model: SettingsModel
    let email: String?

    @Environment(OnboardingModel.self) private var onboarding
    @Environment(SafetyModel.self) private var safety
    @State private var isShowingRules = false
    @State private var isConfirmingLogOut = false
    @State private var isConfirmingDelete = false
    @State private var deleteConfirmations = 0

    var body: some View {
        Form {
            datingSection
            Section {
                NavigationLink {
                    BlockedPeopleScreen()
                } label: {
                    LabeledContent("Blocked people") {
                        if safety.blockedPhase == .ready { Text(safety.blocked.count, format: .number) }
                    }
                }
                Button { isShowingRules = true } label: {
                    LabeledContent("Community rules") { ChevronAccessory() }
                }
                .foregroundStyle(Palette.labelPrimary)
            } header: {
                FormSectionHeader("Privacy and safety")
            }
            .listRowBackground(Palette.surface)

            if let email {
                Section {
                    LabeledContent("Email", value: Self.masked(email))
                        .foregroundStyle(Palette.labelPrimary)
                    NavigationLink("Change password") {
                        ChangePasswordScreen(model: model)
                    }
                } header: {
                    FormSectionHeader("Account")
                }
                .listRowBackground(Palette.surface)
            }

            Section {
                ActionRow(title: "Log out", color: Palette.accent) { isConfirmingLogOut = true }
                ActionRow(title: "Delete account", color: Palette.destructive) { isConfirmingDelete = true }
                    .disabled(model.isDeletingAccount)
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Deleting removes your profile, matches and chats. This can't be undone.")
                    // Testers see which backend they're on; production shows nothing.
                    if let environment = AppEnvironment.label() {
                        Text(verbatim: environment)
                            .font(.caption2)
                            .foregroundStyle(Palette.labelTertiary)
                            .padding(.top, Metrics.space16)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .listRowBackground(Palette.surface)
        }
        .groupedFormStyle()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .toolbarRole(.editor)
        .glassBackButton()
        .task {
            await model.load()
            await safety.loadBlocked()
        }
        .onAppear { model.clearError() }
        .sheet(isPresented: $isShowingRules) {
            CommunityRulesSheet()
                .sheetStyle()
        }
        // Same centered alert as Delete account.
        .alert("Log out?", isPresented: $isConfirmingLogOut) {
            Button("Cancel", role: .cancel) {}
            Button("Log out", role: .destructive) {
                Task { await onboarding.logOutToWelcome() }
            }
        } message: {
            Text("You can log back in anytime with your email and password.")
        }
        .alert("Delete your account?", isPresented: $isConfirmingDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteConfirmations += 1
                Task { await model.deleteAccount() }
            }
        } message: {
            Text("This removes your profile, matches and chats for good. You can't undo this.")
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: deleteConfirmations)
    }

    private var datingSection: some View {
        Section {
            NavigationLink {
                DatingModeScreen(model: model)
            } label: {
                LabeledContent("Dating mode") {
                    if let mode = model.mode { Text(mode.shortTitle) }
                }
            }
            if model.mode == .agent {
                NavigationLink {
                    SettingsBoundariesScreen(model: model)
                } label: {
                    LabeledContent("Agent boundaries") {
                        Text(Self.topicCount(model.sharedTopics.ordered.count))
                    }
                }
            }
        } header: {
            FormSectionHeader("Dating")
        } footer: {
            Text("Switching mode keeps your profile, matches and chats.")
        }
        .listRowBackground(Palette.surface)
    }

    /// "a•••@mail.com": enough to recognise it, without showing it all on screen.
    static func masked(_ email: String) -> String {
        guard let at = email.firstIndex(of: "@"), let first = email.first, at != email.startIndex else { return email }
        return "\(first)•••\(email[at...])"
    }

    static func topicCount(_ count: Int) -> String {
        count == 0 ? String(localized: "None") : String(localized: "\(count) topics")
    }
}

/// A trailing chevron for button rows that open a sheet (NavigationLink draws its own).
private struct ChevronAccessory: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.labelTertiary)
    }
}

/// A centered action row: text across the whole row. The label fills
/// the row so the separator starts at the row's leading inset, like the other rows, instead
/// of under the centered text.
private struct ActionRow: View {
    let title: LocalizedStringKey
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .contentShape(.rect)
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }
}
