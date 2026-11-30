import SwiftUI

/// Single choice: Looking for, Religion, Drinking, Smoking, Children,
/// Family plans. A tap selects (checkmark, `.selection`), saves, and pops after 250 ms.
/// Clear (only with a value) empties it and pops.
struct SingleChoiceDetailScreen: View {
    let title: LocalizedStringKey
    let options: [ProfileOptions.Option]
    let selected: String?
    let onSave: (String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var choice: String?

    init(title: LocalizedStringKey, options: [ProfileOptions.Option], selected: String?, onSave: @escaping (String?) -> Void) {
        self.title = title
        self.options = options
        self.selected = selected
        self.onSave = onSave
        _choice = State(initialValue: selected)
    }

    var body: some View {
        Form {
            Section {
                ForEach(options) { option in
                    SelectableRow(title: LocalizedStringKey(option.label), isSelected: choice == option.key) {
                        pick(option.key)
                    }
                    .listRowBackground(Palette.surface)
                }
            } footer: {
                Text("Leave it empty to hide it from your profile.")
            }
        }
        .groupedFormStyle()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .toolbar {
            if selected != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") { finish(nil) }
                        .tint(Palette.labelPrimary)
                        .glassToolbarButton()
                }
            }
        }
        .animation(Motion.quick, value: choice)
        .sensoryFeedback(.selection, trigger: choice)
    }

    private func pick(_ key: String) {
        guard key != choice else { return }
        choice = key
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            finish(key)
        }
    }

    private func finish(_ value: String?) {
        if value != selected { onSave(value) }
        dismiss()
    }
}
