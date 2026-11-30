import SwiftUI

struct TextFieldRow: View {
    let placeholder: LocalizedStringKey
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text)
            .foregroundStyle(Palette.labelPrimary)
    }
}
