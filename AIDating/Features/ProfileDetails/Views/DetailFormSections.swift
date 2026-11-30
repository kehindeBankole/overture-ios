import SwiftUI

/// Edit Profile, after Bio: Looking for · Prompts · Interests · Basics ·
/// Habits and family. Every row pushes a sub-screen; empty rows show "Add".
/// Each field saves when its sub-screen closes (`ProfileModel.saveDetail`).
struct DetailFormSections: View {
    let model: ProfileModel
    let options: ProfileOptions

    private var details: ProfileDetails { model.details }

    var body: some View {
        Section {
            row("Looking for", value: ProfileOptions.label(details.relationshipGoal, in: options.relationshipGoals), route: .choice(.relationshipGoal))
        } header: {
            FormSectionHeader("Looking for")
        } footer: {
            footer(.lookingFor, "Shown at the top of your profile.")
        }

        Section {
            ForEach(details.prompts, id: \.promptId) { answer in
                NavigationLink(value: DetailRoute.promptAnswer(answer.promptId)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(ProfileOptions.label(answer.promptId, in: options.prompts) ?? "")
                            .font(.footnote)
                            .foregroundStyle(Palette.labelSecondary)
                        Text(answer.answer)
                            .font(.body)
                            .foregroundStyle(Palette.labelPrimary)
                    }
                    .padding(.vertical, 4)
                }
            }
            if details.prompts.count < options.limits.promptsMax {
                NavigationLink(value: DetailRoute.promptPicker) {
                    Text("Add a prompt")
                        .foregroundStyle(Palette.accent)
                        .frame(maxWidth: .infinity)
                }
            }
        } header: {
            FormSectionHeader("Prompts")
        } footer: {
            footer(.prompts, "Answer up to \(options.limits.promptsMax). Each answer is up to \(options.limits.promptAnswerMax) characters.")
        }
        .listRowBackground(Palette.surface)

        Section {
            row("Interests",
                value: details.interests.isEmpty ? nil : String(localized: "\(details.interests.count) of \(options.limits.interestsMax)"),
                route: .multi(.interests))
        } header: {
            FormSectionHeader("Interests")
        } footer: {
            footer(.interests, nil)
        }

        Section {
            row("Area", value: ProfileDetails.present(details.area), route: .text(.area))
            row("Height", value: details.heightCm.map(HeightDetailScreen.format), route: .height)
            row("Job", value: ProfileDetails.present(details.jobTitle), route: .text(.jobTitle))
            row("Education", value: ProfileDetails.present(details.education), route: .text(.education))
            row("Hometown", value: ProfileDetails.present(details.hometown), route: .text(.hometown))
            row("Languages", value: Self.shortList(options.labels(details.languages, in: options.languages)), route: .multi(.languages))
            row("Religion", value: ProfileOptions.label(details.religion, in: options.religions), route: .choice(.religion))
        } header: {
            FormSectionHeader("Basics")
        } footer: {
            footer(.basics, "Area is what you type, never your GPS location.")
        }

        Section {
            row("Drinking", value: ProfileOptions.label(details.drinking, in: options.drinking), route: .choice(.drinking))
            row("Smoking", value: ProfileOptions.label(details.smoking, in: options.smoking), route: .choice(.smoking))
            row("Children", value: ProfileOptions.label(details.hasChildren, in: options.hasChildren), route: .choice(.hasChildren))
            row("Family plans", value: ProfileOptions.label(details.familyPlans, in: options.familyPlans), route: .choice(.familyPlans))
        } header: {
            FormSectionHeader("Habits and family")
        } footer: {
            footer(.habits, "Everything here is optional. Empty rows don't show on your profile.")
        }
    }

    /// A value row: the label, then the value (or "Add" in labelTertiary) and a chevron.
    private func row(_ title: LocalizedStringKey, value: String?, route: DetailRoute) -> some View {
        NavigationLink(value: route) {
            LabeledContent(title) {
                Text(value ?? String(localized: "Add"))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundStyle(value == nil ? Palette.labelTertiary : Palette.labelSecondary)
            }
            .foregroundStyle(Palette.labelPrimary)
        }
        .listRowBackground(Palette.surface)
    }

    @ViewBuilder
    private func footer(_ section: DetailSection, _ text: String?) -> some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            ErrorFooter(message: model.detailErrors[section])
            if let text { Text(text) }
        }
    }

    /// "English, Yoruba" or "English, Yoruba +2".
    static func shortList(_ labels: [String]) -> String? {
        guard !labels.isEmpty else { return nil }
        let shown = labels.prefix(2).joined(separator: ", ")
        return labels.count > 2 ? "\(shown) +\(labels.count - 2)" : shown
    }
}
