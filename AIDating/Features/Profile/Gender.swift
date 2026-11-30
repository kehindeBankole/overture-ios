import SwiftUI

nonisolated enum Gender: String, Codable, CaseIterable, Hashable, Sendable {
    case woman
    case man
    case nonBinary = "non_binary"

    /// Label for "How do you identify?".
    var identityLabel: LocalizedStringKey {
        switch self {
        case .woman: "Woman"
        case .man: "Man"
        case .nonBinary: "Non-binary"
        }
    }

    /// The identity label as a string resource, for joining into one line ("Woman · Yaba").
    var identityLabelResource: LocalizedStringResource {
        switch self {
        case .woman: "Woman"
        case .man: "Man"
        case .nonBinary: "Non-binary"
        }
    }

    /// Plain-text interest label, for joining several into one value ("Women, Men").
    var interestName: String {
        switch self {
        case .woman: String(localized: "Women")
        case .man: String(localized: "Men")
        case .nonBinary: String(localized: "Non-binary people")
        }
    }

    /// Label for "Who would you like to meet?".
    var interestLabel: LocalizedStringKey {
        switch self {
        case .woman: "Women"
        case .man: "Men"
        case .nonBinary: "Non-binary people"
        }
    }
}
