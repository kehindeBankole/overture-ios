import SwiftUI

/// My Profile: "This is how other people see you." Your card, built by the
/// server exactly like a Discover card. Gear → Settings, Edit → Edit Profile sheet.
struct MyProfileScreen: View {
    let model: ProfileModel
    let settings: SettingsModel
    /// Set from Home's profile nudge: opens Edit Profile.
    @Binding var editRequested: Bool

    @Environment(\.scenePhase) private var scenePhase
    @State private var isEditing = false
    @State private var isShowingSettings = false
    @State private var gearTurns = 0

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Profile")
                .navigationBarTitleDisplayMode(.large)
                .containerBackground(Palette.background, for: .navigation)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            gearTurns += 1
                            isShowingSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                // The gear rotates 30° on tap (motion.quick).
                                .rotationEffect(.degrees(Double(gearTurns) * 30))
                                .animation(Motion.quick, value: gearTurns)
                        }
                        .accessibilityLabel("Settings")
                        .glassToolbarButton()
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit") { isEditing = true }
                            .disabled(model.profile == nil)
                            .glassToolbarButton()
                    }
                }
                .navigationDestination(isPresented: $isShowingSettings) {
                    SettingsScreen(model: settings, email: model.me?.user.email)
                }
        }
        .sheet(isPresented: $isEditing) {
            if let profile = model.profile {
                EditProfileSheet(model: model, profile: profile)
            }
        }
        .task { await model.refresh() }
        .onChange(of: editRequested, initial: true) { _, requested in
            guard requested else { return }
            editRequested = false
            isEditing = true
        }
        // Photo links expire after an hour: fetch fresh ones when the app comes back.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refresh() } }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load your profile", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.refresh() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.space24) {
                    Text("This is how other people see you.")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                    if let card = model.card, let profile = model.profile {
                        // The same sections other people see on a Discover card, empties hidden.
                        FullProfileView(
                            profile: DisplayProfile(card: card, profile: profile, photos: model.photos),
                            showsMainPhoto: true,
                            highlighted: model.highlighted,
                            highlightID: model.highlightID
                        )
                    }
                }
                .padding(.horizontal, Metrics.marginSide)
                .padding(.top, Metrics.space8)
                .padding(.bottom, Metrics.space24)
            }
            .softScrollEdges()
            .refreshable { await model.refresh() }
        }
    }
}
