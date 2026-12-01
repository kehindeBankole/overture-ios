import SwiftUI

/// Report {name} and Block {name} (destructive), for a "…" menu.
struct SafetyMenuItems: View {
    let name: String
    @Binding var request: SafetyRequest?

    var body: some View {
        Button("Report \(name)", systemImage: "flag") { request = .report(nil) }
        Button("Block \(name)", systemImage: "nosign", role: .destructive) { request = .block }
    }
}

/// The glass "…" button on a profile: Report and Block.
struct SafetyMenu: View {
    let name: String
    @Binding var request: SafetyRequest?

    var body: some View {
        Menu {
            SafetyMenuItems(name: name, request: $request)
        } label: {
            Image(systemName: "ellipsis")
                .foregroundStyle(Palette.labelPrimary)
        }
        .glassToolbarButton()
        .accessibilityLabel("More")
    }
}
