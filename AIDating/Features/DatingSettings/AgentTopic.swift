import SwiftUI

/// Topics the agent may discuss. Empty means all off.
/// Contact details, exact location and photos are never shared: a hard rule, not a setting.
nonisolated enum AgentTopic: String, Codable, CaseIterable, Hashable, Sendable {
    case job
    case neighbourhood
    case familyPlans = "family_plans"
    case faith

    var title: LocalizedStringKey {
        switch self {
        case .job: "My job"
        case .neighbourhood: "My neighbourhood"
        case .familyPlans: "Kids and family plans"
        case .faith: "Faith and religion"
        }
    }
}
