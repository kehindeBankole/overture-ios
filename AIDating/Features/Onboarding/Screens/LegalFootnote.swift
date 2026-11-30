import SwiftUI

/// "By continuing, you agree to our Terms and Privacy Policy." Always visible: it is what the
/// user agrees to. "Terms" and "Privacy Policy" become underlined links only once both URLs exist;
/// until then the sentence is plain text so nothing looks tappable.
struct LegalFootnote: View {
    var terms: URL? = AppLinks.terms
    var privacyPolicy: URL? = AppLinks.privacyPolicy

    var body: some View {
        Text(sentence)
            .font(.footnote)
            .foregroundStyle(Palette.labelSecondary)
            .tint(Palette.labelPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private var sentence: AttributedString {
        let links = terms.flatMap { terms in privacyPolicy.map { (terms, $0) } }
        var result = AttributedString(localized: "By continuing, you agree to our ")
        result += part(String(localized: "Terms"), link: links?.0)
        result += AttributedString(localized: " and ")
        result += part(String(localized: "Privacy Policy"), link: links?.1)
        result += AttributedString(".")
        return result
    }

    private func part(_ text: String, link: URL?) -> AttributedString {
        var part = AttributedString(text)
        if let link {
            part.link = link
            part.underlineStyle = .single
            part.foregroundColor = Palette.labelPrimary
        }
        return part
    }
}

#Preview {
    VStack(spacing: 24) {
        LegalFootnote()
        LegalFootnote(terms: URL(string: "https://example.com/terms"), privacyPolicy: URL(string: "https://example.com/privacy"))
    }
    .padding()
}
