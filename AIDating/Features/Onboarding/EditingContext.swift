import SwiftUI

/// The profile and dating-settings screens are reused from Settings. Onboarding says "Continue"; Settings says "Save".
enum EditingContext {
    case onboarding
    case settings

    var primaryTitle: LocalizedStringKey {
        switch self {
        case .onboarding: "Continue"
        case .settings: "Save"
        }
    }
}
