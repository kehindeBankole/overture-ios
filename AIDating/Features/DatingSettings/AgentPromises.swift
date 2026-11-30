import SwiftUI

/// What the agent will and will never do (Meet Your Agent). One copy, so onboarding and
/// Settings show the same promise the consent version refers to.
enum AgentPromises {
    static let will: [LocalizedStringKey] = [
        "Talk with other people's agents who also opted in",
        "Explain why it suggests someone",
        "Ask you before any introduction",
    ]
    static let never: [LocalizedStringKey] = [
        "Message anyone as you",
        "Agree to a date or a relationship for you",
        "Share your contact details or private information",
    ]
}
