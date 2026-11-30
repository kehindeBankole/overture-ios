import SwiftUI

/// Edit Profile, with the photo grid at the top. Name, gender, interests and
/// bio are a draft saved on Done. Photos and the profile
/// details (Looking for … Family plans) save at once, each when its sub-screen closes.
struct EditProfileSheet: View {
    let model: ProfileModel
    private let original: ProfileDraft
    private let dateOfBirth: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(ProfileOptionsStore.self) private var optionsStore
    @State private var draft: ProfileDraft
    @State private var path: [DetailRoute] = []
    @State private var isConfirmingDiscard = false
    @State private var lockWiggles = 0
    @State private var bioLimitHits = 0

    init(model: ProfileModel, profile: Profile) {
        self.model = model
        original = ProfileDraft(profile)
        dateOfBirth = profile.dateOfBirth
        _draft = State(initialValue: ProfileDraft(profile))
    }

    private var hasChanges: Bool { draft != original }

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                photosSection
                nameSection
                aboutSection
                meetSection
                bioSection
                if let options = optionsStore.options {
                    DetailFormSections(model: model, options: options)
                }
            }
            .navigationDestination(for: DetailRoute.self) { route in
                if let options = optionsStore.options {
                    DetailDestination(route: route, model: model, options: options) { path.removeAll() }
                }
            }
            .task { await optionsStore.loadIfNeeded() }
            .groupedFormStyle()
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasChanges { isConfirmingDiscard = true } else { dismiss() }
                    }
                    .tint(Palette.labelPrimary)
                    .glassToolbarButton()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        Task { if await model.save(draft) { dismiss() } }
                    }
                    .prominentToolbarButton()
                    // Done always closes; with draft changes it saves them first.
                    .disabled(!draft.isValid || model.isSaving)
                }
            }
            .confirmationDialog("Discard changes?", isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
                Button("Discard Changes", role: .destructive) { dismiss() }
                Button("Keep Editing", role: .cancel) {}
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .presentationDetents([.large])
        .sheetStyle()
    }

    // MARK: Sections

    private var photosSection: some View {
        Section {
            EditPhotosGrid(model: model)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        } header: {
            FormSectionHeader("Photos")
        } footer: {
            VStack(alignment: .leading, spacing: Metrics.space8) {
                ErrorFooter(message: model.photoError)
                Text("Add up to 6. Your main photo shows first in Discover. Hold to reorder.")
            }
        }
    }

    private var nameSection: some View {
        Section {
            TextField("First name", text: $draft.displayName)
                .textContentType(.givenName)
                .foregroundStyle(Palette.labelPrimary)
                .listRowBackground(Palette.surface)
        } header: {
            FormSectionHeader("First name")
        } footer: {
            Text("This is how you appear to others.")
        }
    }

    private var aboutSection: some View {
        Section {
            // Locked: tapping wiggles the lock; the footer explains why. No sheet.
            Button { lockWiggles += 1 } label: {
                LabeledContent("Date of birth") {
                    HStack(spacing: 6) {
                        Text(formattedDateOfBirth)
                        Image(systemName: "lock.fill")
                            .font(.footnote)
                            .symbolEffect(.wiggle, value: lockWiggles)
                    }
                }
            }
            .foregroundStyle(Palette.labelPrimary)
            .accessibilityHint("Can't be changed.")
            NavigationLink {
                GenderPickerList(selection: $draft.gender)
            } label: {
                LabeledContent("Gender") {
                    if let gender = draft.gender { Text(gender.identityLabel) }
                }
            }
            ToggleRow(title: "Show gender on profile", isOn: $draft.showGenderOnProfile)
        } header: {
            FormSectionHeader("About you")
        } footer: {
            Text("Date of birth can't be changed after sign-up. People see your age, never the date.")
        }
        .listRowBackground(Palette.surface)
    }

    private var meetSection: some View {
        Section {
            NavigationLink {
                InterestedInPickerList(selection: $draft.interestedIn)
            } label: {
                LabeledContent("Interested in") {
                    Text(Gender.allCases.filter(draft.interestedIn.contains).map(\.interestName).joined(separator: ", "))
                }
            }
            .listRowBackground(Palette.surface)
        } header: {
            FormSectionHeader("Who you want to meet")
        } footer: {
            Text("Only used for matching. Never shown on your profile.")
        }
    }

    private var bioSection: some View {
        Section {
            VStack(alignment: .trailing, spacing: Metrics.space8) {
                TextField("Tell people a little about you", text: $draft.bio, axis: .vertical)
                    .lineLimit(4...10)
                    .foregroundStyle(Palette.labelPrimary)
                    .onChange(of: draft.bio) { _, bio in
                        if bio.count > ProfileDraft.bioLimit {
                            draft.bio = String(bio.prefix(ProfileDraft.bioLimit))
                            bioLimitHits += 1
                        }
                    }
                Text("\(draft.bio.count)/\(ProfileDraft.bioLimit)")
                    .font(.footnote)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(draft.bio.count)))
                    .animation(Motion.quick, value: draft.bio.count)
                    // Turns red at 480 and shakes once at 500.
                    .foregroundStyle(draft.bio.count >= 480 ? Palette.destructive : Palette.labelTertiary)
                    .shakeOnError(trigger: bioLimitHits)
                    .accessibilityLabel("\(draft.bio.count) of \(ProfileDraft.bioLimit) characters")
            }
            .listRowBackground(Palette.surface)
        } header: {
            FormSectionHeader("Bio")
        } footer: {
            VStack(alignment: .leading, spacing: Metrics.space8) {
                ErrorFooter(message: model.saveError)
                Text("Optional.")
            }
        }
    }

    private var formattedDateOfBirth: String {
        guard let dateOfBirth, let date = BirthDate.date(from: dateOfBirth) else { return "" }
        return date.formatted(.dateTime.day().month(.abbreviated).year())
    }
}
