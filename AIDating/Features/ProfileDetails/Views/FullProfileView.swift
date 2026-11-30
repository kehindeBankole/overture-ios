import SwiftUI

/// The profile sections (someone's full profile, and My Profile): identity with
/// the "Looking for" chip, About, photo 2, Basics, prompt 1, photo 3, Interests, prompt 2,
/// the remaining photos alternating with what's left, then "Why you're seeing {name}".
/// Every section with no data is hidden; nothing is ever a placeholder.
struct FullProfileView: View {
    let profile: DisplayProfile
    /// My Profile shows the main photo after the identity; the full profile shows it as the hero above.
    var showsMainPhoto = false
    /// My Profile: parts to flash after a save.
    var highlighted: Set<ProfileField> = []
    var highlightID = 0

    @Environment(ProfileOptionsStore.self) private var optionsStore
    @Environment(\.viewerDatingMode) private var viewerMode

    private var options: ProfileOptions? { optionsStore.options }
    private var details: ProfileDetails { profile.details }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.space24) {
            identity
                .flashHighlight(isActive: !highlighted.isDisjoint(with: [.name, .gender]), trigger: highlightID)
            if showsMainPhoto, let main = profile.photos.first {
                photo(main)
                    .flashHighlight(isActive: highlighted.contains(.photo), trigger: highlightID)
            }
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await optionsStore.loadIfNeeded() }
    }

    // MARK: Order

    private enum Block {
        case about(String)
        case photo(URL)
        case basics([(String, String)])
        case prompt(question: String, answer: String)
        case interests([String])
        case reasons([String])
    }

    /// Fixed order, empties dropped, then photos 4–6 alternate with the remaining sections.
    private var blocks: [Block] {
        let extraPhotos = Array(profile.photos.dropFirst())
        var photos = extraPhotos.makeIterator()
        var prompts = promptBlocks.makeIterator()

        var ordered: [Block] = []
        if let bio = ProfileDetails.present(profile.bio) { ordered.append(.about(bio)) }
        if let next = photos.next() { ordered.append(.photo(next)) }
        if !basicChips.isEmpty { ordered.append(.basics(basicChips)) }
        if let next = prompts.next() { ordered.append(next) }
        if let next = photos.next() { ordered.append(.photo(next)) }
        if !interestLabels.isEmpty { ordered.append(.interests(interestLabels)) }
        if let next = prompts.next() { ordered.append(next) }

        // What's left: more prompts, alternating with photos 4–6.
        var rest: [Block] = []
        while let prompt = prompts.next() { rest.append(prompt) }
        var remainingPhotos: [Block] = []
        while let photo = photos.next() { remainingPhotos.append(.photo(photo)) }
        while !rest.isEmpty || !remainingPhotos.isEmpty {
            if !remainingPhotos.isEmpty { ordered.append(remainingPhotos.removeFirst()) }
            if !rest.isEmpty { ordered.append(rest.removeFirst()) }
        }

        if showsReasons { ordered.append(.reasons(Array(profile.reasons.prefix(3)))) }
        return ordered
    }

    private var showsReasons: Bool {
        !profile.reasons.isEmpty && (viewerMode == .discovery || viewerMode == .agent)
    }

    private var promptBlocks: [Block] {
        details.prompts.compactMap { answer in
            guard let question = ProfileOptions.label(answer.promptId, in: options?.prompts ?? []),
                  let text = ProfileDetails.present(answer.answer) else { return nil }
            return .prompt(question: question, answer: text)
        }
    }

    private var interestLabels: [String] {
        options?.labels(details.interests, in: options?.interests ?? []) ?? []
    }

    /// (symbol, text) in display order: height, job, education, hometown, religion,
    /// languages, drinking, smoking, children.
    private var basicChips: [(String, String)] {
        var chips: [(String, String)] = []
        if let cm = details.heightCm { chips.append(("ruler", HeightDetailScreen.format(cm))) }
        if let job = ProfileDetails.present(details.jobTitle) { chips.append(("briefcase", job)) }
        if let education = ProfileDetails.present(details.education) { chips.append(("graduationcap", education)) }
        if let hometown = ProfileDetails.present(details.hometown) {
            chips.append(("house", String(localized: "From \(hometown)")))
        }
        guard let options else { return chips }
        if let religion = ProfileOptions.label(details.religion, in: options.religions) { chips.append(("book.closed", religion)) }
        let languages = options.labels(details.languages, in: options.languages)
        if !languages.isEmpty { chips.append(("bubble.left.and.bubble.right", languages.joined(separator: ", "))) }
        if let drinking = ProfileOptions.label(details.drinking, in: options.drinking) {
            chips.append(("wineglass", String(localized: "Drinks: \(drinking)")))
        }
        if let smoking = ProfileOptions.label(details.smoking, in: options.smoking) {
            chips.append(("smoke", String(localized: "Smokes: \(smoking)")))
        }
        if let children = ProfileOptions.label(details.hasChildren, in: options.hasChildren) {
            chips.append(("figure.and.child.holdinghands", children))
        }
        if let plans = ProfileOptions.label(details.familyPlans, in: options.familyPlans) {
            chips.append(("figure.and.child.holdinghands", plans))
        }
        return chips
    }

    // MARK: Views

    private var identity: some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            // "Man · Lekki, Lagos": empty parts are left out, no distance (no GPS).
            VStack(alignment: .leading, spacing: 4) {
                Text("\(profile.name), \(profile.age)")
                    .font(.editorialLargeTitle)
                    .foregroundStyle(Palette.labelPrimary)
                if let line = Self.identityLine(gender: profile.gender, area: details.area) {
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(Palette.labelSecondary)
                }
            }
            if let goal = ProfileOptions.label(details.relationshipGoal, in: options?.relationshipGoals ?? []) {
                Text("Looking for: \(goal)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Palette.accent.opacity(0.12), in: .capsule)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// "{gender} · {area}", leaving out empty parts; nil when both are empty.
    static func identityLine(gender: Gender?, area: String?) -> String? {
        let parts = [gender.map { String(localized: $0.identityLabelResource) }, ProfileDetails.present(area)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func view(for block: Block) -> some View {
        switch block {
        case .about(let bio):
            card {
                caption("About")
                Text(bio)
                    .font(.title3)
                    .foregroundStyle(Palette.labelPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .flashHighlight(isActive: highlighted.contains(.bio), trigger: highlightID)
        case .photo(let url):
            photo(url)
        case .basics(let chips):
            card {
                caption("Basics")
                FlowLayout {
                    ForEach(Array(chips.enumerated()), id: \.offset) { _, chip in
                        InfoChip(text: chip.1, systemImage: chip.0)
                    }
                }
            }
        case .prompt(let question, let answer):
            card {
                caption(question)
                Text(answer)
                    .font(.editorialTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .interests(let labels):
            card {
                caption("Interests")
                FlowLayout {
                    ForEach(labels, id: \.self) { InfoChip(text: $0) }
                }
            }
        case .reasons(let reasons):
            card {
                Text("Why you're seeing \(profile.name)")
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(reasons, id: \.self) { reason in
                        Label {
                            Text(reason).foregroundStyle(Palette.labelPrimary)
                        } icon: {
                            Circle().fill(Palette.accent).frame(width: 6, height: 6)
                        }
                        .font(.subheadline)
                    }
                }
                Text("Based on what you both shared. Not a prediction.")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
            }
        }
    }

    private func photo(_ url: URL) -> some View {
        ProfilePhoto(url: url, initials: profile.initials)
            .aspectRatio(370.0 / 463.0, contentMode: .fit)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Palette.labelSecondary)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
        .accessibilityElement(children: .combine)
    }
}
