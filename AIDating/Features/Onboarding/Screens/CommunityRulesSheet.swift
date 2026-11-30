import SwiftUI

/// "I agree" checks the box and dismisses;
/// "Done" only dismisses. From Settings there is nothing to agree to: pass no `onAgree`.
struct CommunityRulesSheet: View {
    var onAgree: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var isVisible = false

    private struct Rule: Identifiable {
        let id: Int
        let systemImage: String
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
    }

    private let rules = [
        Rule(id: 0, systemImage: "person", title: "Be yourself", detail: "Your name, age and photos are really you."),
        Rule(id: 1, systemImage: "heart", title: "Be kind", detail: "Treat people the way you want to be treated."),
        Rule(id: 2, systemImage: "lock", title: "Protect privacy", detail: "Keep personal details private until you are ready."),
        Rule(id: 3, systemImage: "flag", title: "Speak up", detail: "Report anything that feels wrong. We review every report."),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(rules) { rule in
                        IconDetailRow(systemImage: rule.systemImage, title: rule.title, detail: rule.detail)
                            .listRowBackground(Palette.surface)
                            .fadeUp(isVisible: isVisible, index: rule.id)
                    }
                } header: {
                    OnboardingSectionHeader(
                        title: "A few commitments.",
                        subtitle: "Everyone here agrees to the same four things."
                    )
                }
            }
            .groupedFormStyle()
            .containerBackground(Palette.background, for: .navigation)
            .navigationTitle("Community Rules")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .prominentToolbarButton()
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let onAgree {
                    BottomActionBar {
                        PrimaryButton(title: "I agree") {
                            onAgree()
                            dismiss()
                        }
                    }
                }
            }
            .onAppear { isVisible = true }
        }
        .presentationDetents([.large])
    }
}
