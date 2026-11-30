import SwiftUI

/// Edit Profile → Gender. One choice; edits the draft, saved with Done.
struct GenderPickerList: View {
    @Binding var selection: Gender?

    var body: some View {
        Form {
            Section {
                ForEach(Gender.allCases, id: \.self) { option in
                    SelectableRow(title: option.identityLabel, isSelected: selection == option) {
                        selection = option
                    }
                    .listRowBackground(Palette.surface)
                }
            }
        }
        .groupedFormStyle()
        .navigationTitle("Gender")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
    }
}
