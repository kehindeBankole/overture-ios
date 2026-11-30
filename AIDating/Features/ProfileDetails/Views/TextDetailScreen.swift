import SwiftUI

/// Text: Area, Job, Education, Hometown. Keyboard up on appear, counter
/// "{n}/60" (destructive at the limit), typing stops at 60. Trimmed text saves on back;
/// empty clears.
struct TextDetailScreen: View {
    let title: LocalizedStringKey
    let placeholder: LocalizedStringKey
    let text: String?
    let limit: Int
    let onSave: (String?) -> Void

    @FocusState private var isFocused: Bool
    @State private var draft: String

    init(title: LocalizedStringKey, placeholder: LocalizedStringKey, text: String?, limit: Int, onSave: @escaping (String?) -> Void) {
        self.title = title
        self.placeholder = placeholder
        self.text = text
        self.limit = limit
        self.onSave = onSave
        _draft = State(initialValue: text ?? "")
    }

    var body: some View {
        Form {
            Section {
                TextField(placeholder, text: $draft)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .foregroundStyle(Palette.labelPrimary)
                    .onChange(of: draft) { _, new in
                        if new.count > limit { draft = String(new.prefix(limit)) }
                    }
                    .listRowBackground(Palette.surface)
            } footer: {
                HStack {
                    Spacer()
                    Text("\(draft.count)/\(limit)")
                        .monospacedDigit()
                        .foregroundStyle(draft.count >= limit ? Palette.destructive : Palette.labelSecondary)
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .onAppear { isFocused = true }
        .onDisappear {
            let trimmed = ProfileDetails.present(draft)
            if trimmed != ProfileDetails.present(text) { onSave(trimmed) }
        }
    }
}
