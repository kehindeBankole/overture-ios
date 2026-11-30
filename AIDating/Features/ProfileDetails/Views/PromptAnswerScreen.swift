import SwiftUI

/// Prompt answer: the question as the header, a vertical text field
/// (max 200) with a counter. Save is disabled while empty and pops back to the form. Remove prompt
/// (when editing) asks first.
struct PromptAnswerScreen: View {
    let prompt: ProfileOptions.Option
    let answer: String?
    let maxLength: Int
    let onSave: (PromptAnswer) -> Void
    let onRemove: (() -> Void)?

    @FocusState private var isFocused: Bool
    @State private var draft: String
    @State private var isConfirmingRemove = false

    init(prompt: ProfileOptions.Option, answer: String?, maxLength: Int, onSave: @escaping (PromptAnswer) -> Void, onRemove: (() -> Void)?) {
        self.prompt = prompt
        self.answer = answer
        self.maxLength = maxLength
        self.onSave = onSave
        self.onRemove = onRemove
        _draft = State(initialValue: answer ?? "")
    }

    private var trimmed: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Form {
            Section {
                TextField("Your answer", text: $draft, axis: .vertical)
                    .lineLimit(4...8)
                    .focused($isFocused)
                    .foregroundStyle(Palette.labelPrimary)
                    .onChange(of: draft) { _, new in
                        if new.count > maxLength { draft = String(new.prefix(maxLength)) }
                    }
                    .listRowBackground(Palette.surface)
            } header: {
                Text(prompt.label)
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                    .textCase(nil)
                    .padding(.bottom, Metrics.space8)
            } footer: {
                HStack {
                    Spacer()
                    Text("\(draft.count)/\(maxLength)")
                        .monospacedDigit()
                        .foregroundStyle(draft.count >= maxLength ? Palette.destructive : Palette.labelSecondary)
                }
            }

            if onRemove != nil {
                Section {
                    Button("Remove prompt", role: .destructive) { isConfirmingRemove = true }
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(Palette.destructive)
                        .listRowBackground(Palette.surface)
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Prompt")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                // The form pops back to itself (from the prompt picker too).
                Button("Save") { onSave(PromptAnswer(promptId: prompt.key, answer: trimmed)) }
                .prominentToolbarButton()
                .disabled(trimmed.isEmpty || trimmed == answer)
            }
        }
        .confirmationDialog("Remove this prompt?", isPresented: $isConfirmingRemove, titleVisibility: .visible) {
            Button("Remove prompt", role: .destructive) { onRemove?() }
            Button("Cancel", role: .cancel) {}
        }
        .onAppear { isFocused = true }
    }
}
