import SwiftUI

/// Searchable list of real countries (ISO 3166-1 alpha-2). Selecting one pops back.
struct CountryPickerScreen: View {
    @Binding var selection: String?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private let countries = CountryCatalog.all()

    var body: some View {
        List(filtered) { country in
            Button {
                selection = country.code
                dismiss()
            } label: {
                HStack {
                    Text(country.name)
                        .foregroundStyle(Palette.labelPrimary)
                    Spacer()
                    if country.code == selection {
                        Image(systemName: "checkmark")
                            .fontWeight(.semibold)
                            .foregroundStyle(Palette.accent)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.rect)
            }
            .listRowBackground(Palette.surface)
            .accessibilityAddTraits(country.code == selection ? .isSelected : [])
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background)
        // Pushed with a NavigationLink, so it needs its own container background; otherwise the
        // system white/black shows around the keyboard while searching.
        .containerBackground(Palette.background, for: .navigation)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search countries")
        .navigationTitle("Country")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var filtered: [Country] {
        guard !query.isEmpty else { return countries }
        return countries.filter { $0.name.localizedStandardContains(query) || $0.code.localizedStandardContains(query) }
    }
}
