import SwiftUI

/// How the user dates. Discovery is pre-selected in onboarding.
nonisolated enum DatingMode: String, Codable, CaseIterable, Hashable, Sendable {
    case agent, discovery, manual

    var title: LocalizedStringKey {
        switch self {
        case .agent: "Agent Mode"
        case .discovery: "Discovery Mode"
        case .manual: "Manual Mode"
        }
    }

    /// Value on the Settings row, e.g. "Agent".
    var shortTitle: LocalizedStringKey {
        switch self {
        case .agent: "Agent"
        case .discovery: "Discovery"
        case .manual: "Manual"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .agent: "Your agent talks with other opted-in agents and suggests introductions. You decide who to meet."
        case .discovery: "We recommend people who fit you. No agent conversations."
        case .manual: "Browse profiles yourself. Like, pass and match the classic way."
        }
    }

    var systemImage: String {
        switch self {
        case .agent: "sparkles"
        case .discovery: "safari"
        case .manual: "heart"
        }
    }
}
