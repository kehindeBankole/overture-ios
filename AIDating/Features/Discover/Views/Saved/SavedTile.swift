import SwiftUI

/// A Saved tile: the shared grid tile with "Saved {relative}".
struct SavedTile: View {
    let item: SavedPerson

    var body: some View {
        PersonGridTile(person: item.person, caption: String(localized: "Saved \(PersonGridTile.relative(item.savedAt))"))
    }
}
