import SwiftUI

/// Choose a prompt: the questions; ones already answered are dimmed and
/// disabled. A tap pushes the answer screen.
struct PromptPickerScreen: View {
    let prompts: [ProfileOptions.Option]
    let answeredIds: Set<String>

    var body: some View {
        Form {
            Section {
                ForEach(prompts) { prompt in
                    let used = answeredIds.contains(prompt.key)
                    NavigationLink(value: DetailRoute.promptAnswer(prompt.key)) {
                        Text(prompt.label)
                            .foregroundStyle(Palette.labelPrimary)
                    }
                    .disabled(used)
                    .opacity(used ? 0.4 : 1)
                    .listRowBackground(Palette.surface)
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Choose a prompt")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
    }
}
