import SwiftUI

/// Builds the detail sub-screen for a route, wired to save through `ProfileModel`.
struct DetailDestination: View {
    let route: DetailRoute
    let model: ProfileModel
    let options: ProfileOptions
    /// Pops the sheet back to the form (after a prompt is saved or removed).
    let backToForm: () -> Void

    private var details: ProfileDetails { model.details }

    var body: some View {
        switch route {
        case .choice(let field):
            choice(field)
        case .height:
            HeightDetailScreen(limits: options.limits, heightCm: details.heightCm) { save(.heightCm($0)) }
        case .text(let field):
            text(field)
        case .multi(.interests):
            MultiSelectDetailScreen(title: "Interests", options: options.interests, selected: details.interests,
                                    limit: options.limits.interestsMax) { save(.interests($0)) }
        case .multi(.languages):
            MultiSelectDetailScreen(title: "Languages", options: options.languages, selected: details.languages,
                                    limit: options.limits.languagesMax) { save(.languages($0)) }
        case .promptPicker:
            PromptPickerScreen(prompts: options.prompts, answeredIds: Set(details.prompts.map(\.promptId)))
        case .promptAnswer(let key):
            if let prompt = options.prompts.first(where: { $0.key == key }) {
                let existing = details.prompts.first { $0.promptId == key }
                PromptAnswerScreen(
                    prompt: prompt,
                    answer: existing?.answer,
                    maxLength: options.limits.promptAnswerMax,
                    onSave: { savePrompt($0) },
                    onRemove: existing == nil ? nil : { removePrompt(key) }
                )
            }
        }
    }

    @ViewBuilder
    private func choice(_ field: DetailRoute.ChoiceField) -> some View {
        switch field {
        case .relationshipGoal:
            SingleChoiceDetailScreen(title: "Looking for", options: options.relationshipGoals, selected: details.relationshipGoal) { save(.relationshipGoal($0)) }
        case .religion:
            SingleChoiceDetailScreen(title: "Religion", options: options.religions, selected: details.religion) { save(.religion($0)) }
        case .drinking:
            SingleChoiceDetailScreen(title: "Drinking", options: options.drinking, selected: details.drinking) { save(.drinking($0)) }
        case .smoking:
            SingleChoiceDetailScreen(title: "Smoking", options: options.smoking, selected: details.smoking) { save(.smoking($0)) }
        case .hasChildren:
            SingleChoiceDetailScreen(title: "Children", options: options.hasChildren, selected: details.hasChildren) { save(.hasChildren($0)) }
        case .familyPlans:
            SingleChoiceDetailScreen(title: "Family plans", options: options.familyPlans, selected: details.familyPlans) { save(.familyPlans($0)) }
        }
    }

    @ViewBuilder
    private func text(_ field: DetailRoute.TextDetail) -> some View {
        let limit = options.limits.textMax
        switch field {
        case .area:
            TextDetailScreen(title: "Area", placeholder: "e.g. Yaba, Lagos", text: details.area, limit: limit) { save(.area($0)) }
        case .jobTitle:
            TextDetailScreen(title: "Job", placeholder: "Your job title", text: details.jobTitle, limit: limit) { save(.jobTitle($0)) }
        case .education:
            TextDetailScreen(title: "Education", placeholder: "Where you studied", text: details.education, limit: limit) { save(.education($0)) }
        case .hometown:
            TextDetailScreen(title: "Hometown", placeholder: "Where you grew up", text: details.hometown, limit: limit) { save(.hometown($0)) }
        }
    }

    private func save(_ patch: DetailPatch) {
        Task { await model.saveDetail(patch) }
    }

    /// Replaces the answer for that prompt, or adds it at the end. Sends the whole list.
    private func savePrompt(_ answer: PromptAnswer) {
        var prompts = details.prompts
        if let index = prompts.firstIndex(where: { $0.promptId == answer.promptId }) {
            prompts[index] = answer
        } else {
            prompts.append(answer)
        }
        save(.prompts(prompts))
        backToForm()
    }

    private func removePrompt(_ key: String) {
        save(.prompts(details.prompts.filter { $0.promptId != key }))
        backToForm()
    }
}
