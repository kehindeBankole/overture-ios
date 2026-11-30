import SwiftUI

/// Editorial (serif) styles, in New York via `.serif`.
/// Use only for expressive headlines: screen titles, name and age, empty-state titles.
extension Font {
    static let editorialLargeTitle = Font.system(.largeTitle, design: .serif)
    static let editorialTitle = Font.system(.title, design: .serif)
}
