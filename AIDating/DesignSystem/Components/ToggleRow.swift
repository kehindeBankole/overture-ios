import SwiftUI

struct ToggleRow: View {
    let title: LocalizedStringKey
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
            .tint(Palette.accent)
            .foregroundStyle(Palette.labelPrimary)
            .sensoryFeedback(trigger: isOn) { _, newValue in
                newValue ? .impact(weight: .light) : nil
            }
    }
}
