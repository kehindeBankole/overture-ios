/// Up to 3 openers built from the other person's profile: a prompt, an interest, a basic.
/// Any without data is left out. Tapping one fills the composer; it is never sent for you.
nonisolated enum ChatStarters {
    static func make(for person: PersonCard, options: ProfileOptions?) -> [String] {
        var starters: [String] = []
        let details = person.details

        if let prompt = details.prompts.first, let answer = ProfileDetails.present(prompt.answer) {
            let short = answer.count > 48 ? String(answer.prefix(48)).trimmingCharacters(in: .whitespaces) + "…" : answer
            starters.append(String(localized: "You said “\(short)”. Tell me more?"))
        }
        if let interest = details.interests.first,
           let label = ProfileOptions.label(interest, in: options?.interests ?? []) {
            starters.append(String(localized: "\(label)! What got you into it?"))
        }
        if let area = ProfileDetails.present(details.area) {
            starters.append(String(localized: "What's your favourite spot around \(area)?"))
        } else if let hometown = ProfileDetails.present(details.hometown) {
            starters.append(String(localized: "What do you miss most about \(hometown)?"))
        } else if let job = ProfileDetails.present(details.jobTitle) {
            starters.append(String(localized: "What's the best part of being a \(job.lowercased())?"))
        }
        return Array(starters.prefix(3))
    }
}
