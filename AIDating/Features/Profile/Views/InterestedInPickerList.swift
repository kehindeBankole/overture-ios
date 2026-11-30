import SwiftUI

/// Edit Profile → Interested in. One or more; the last choice can't be removed.
struct InterestedInPickerList: View {
    @Binding var selection: Set<Gender>

    var body: some View {
        Form {
            Section {
                ForEach(Gender.allCases, id: \.self) { option in
                    SelectableRow(title: option.interestLabel, isSelected: selection.contains(option)) {
                        if selection.contains(option) {
                            if selection.count > 1 { selection.remove(option) }
                        } else {
                            selection.insert(option)
                        }
                    }
                    .listRowBackground(Palette.surface)
                }
            } footer: {
                Text("Choose all that apply. Only used for matching. Never shown on your profile.")
            }
        }
        .groupedFormStyle()
        .navigationTitle("Interested in")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
    }
}
