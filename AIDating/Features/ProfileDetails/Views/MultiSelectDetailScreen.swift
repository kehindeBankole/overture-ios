import SwiftUI

/// Multi-select: Interests (≤ 10) and Languages (≤ 5) as wrapping chips.
/// At the limit the others dim to 40 % and a tap gives `.error`. Clear deselects all.
/// Saved on back.
struct MultiSelectDetailScreen: View {
    let title: LocalizedStringKey
    let options: [ProfileOptions.Option]
    let selected: [String]
    let limit: Int
    let onSave: ([String]) -> Void

    @State private var picked: [String]
    @State private var errorCount = 0

    init(title: LocalizedStringKey, options: [ProfileOptions.Option], selected: [String], limit: Int, onSave: @escaping ([String]) -> Void) {
        self.title = title
        self.options = options
        self.selected = selected
        self.limit = limit
        self.onSave = onSave
        _picked = State(initialValue: selected)
    }

    private var isFull: Bool { picked.count >= limit }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space16) {
                Text("Pick up to \(limit). \(picked.count) of \(limit) picked.")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .contentTransition(.numericText(value: Double(picked.count)))
                FlowLayout {
                    ForEach(options) { option in
                        let isOn = picked.contains(option.key)
                        SelectableChip(title: option.label, isSelected: isOn, isDimmed: isFull && !isOn) {
                            toggle(option.key)
                        }
                    }
                }
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.vertical, Metrics.space16)
        }
        .softScrollEdges()
        .background(Palette.background)
        .containerBackground(Palette.background, for: .navigation)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .toolbar {
            if !picked.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") { picked = [] }
                        .tint(Palette.labelPrimary)
                        .glassToolbarButton()
                }
            }
        }
        .animation(Motion.quick, value: picked)
        .sensoryFeedback(.selection, trigger: picked)
        .sensoryFeedback(.error, trigger: errorCount)
        .onDisappear {
            if picked != selected { onSave(picked) }
        }
    }

    private func toggle(_ key: String) {
        if let index = picked.firstIndex(of: key) {
            picked.remove(at: index)
        } else if isFull {
            errorCount += 1
        } else {
            picked.append(key)
        }
    }
}
