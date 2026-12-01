import SwiftUI

/// The app after onboarding: an icon-only floating tab bar (system Liquid Glass on iOS 26).
/// My Agent is a placeholder. Opens on Home. Owns the foreground WebSocket and routes its events to the models.
struct MainTabView: View {
    @Environment(OnboardingModel.self) private var onboarding
    @State private var selection: AppTab = .home
    @State private var home: HomeModel
    /// Home's profile nudge: open Edit Profile in the Profile tab.
    @State private var profileEditRequested = false
    @State private var discover: DiscoverModel
    @State private var profile: ProfileModel
    @State private var settings: SettingsModel
    @State private var saved: SavedModel
    @State private var likes: LikesModel
    @State private var notifications: NotificationsModel
    @State private var chats: ChatStore
    @State private var safety: SafetyModel
    private let realtime: RealtimeClient
    @Environment(\.scenePhase) private var scenePhase
    /// "Say hello" on the match screen: the chat to open in the Matches tab.
    @State private var pendingChat: Match?

    init(home: HomeModel, discover: DiscoverModel, chats: ChatStore, realtime: RealtimeClient, profile: ProfileModel, settings: SettingsModel, saved: SavedModel, likes: LikesModel, notifications: NotificationsModel, safety: SafetyModel) {
        self.realtime = realtime
        _home = State(initialValue: home)
        _chats = State(initialValue: chats)
        _notifications = State(initialValue: notifications)
        // A block or report hides the person everywhere at once.
        safety.onPersonRemoved = { [weak discover, weak saved, weak likes, weak chats, weak notifications, weak home] userId in
            discover?.removePerson(userId)
            saved?.removePerson(userId)
            likes?.removePerson(userId)
            chats?.removePerson(userId)
            notifications?.removePerson(userId)
            Task { await home?.refresh() }
        }
        // The block failed after all: the deck puts them back; the other lists reload.
        safety.onPersonRestored = { [weak discover, weak saved, weak likes, weak chats, weak home] userId in
            discover?.restorePerson(userId)
            Task {
                await chats?.restorePerson(userId)
                await saved?.refresh()
                await likes?.refresh()
                await home?.refresh()
            }
        }
        _safety = State(initialValue: safety)
        likes.onMatch = { [weak discover] match in discover?.match = match }
        likes.onMatchesChanged = { [weak chats] in Task { await chats?.refresh() } }
        _likes = State(initialValue: likes)
        // Discover and Saved share people: a save adds to Saved, a like from Saved can match.
        discover.onSaved = { [weak saved] person in saved?.noteSaved(person) }
        saved.onMatch = { [weak discover] match in discover?.match = match }
        _settings = State(initialValue: settings)
        _saved = State(initialValue: saved)
        _discover = State(initialValue: discover)
        _profile = State(initialValue: profile)
    }

    var body: some View {
        TabView(selection: $selection) {
            Tab(value: AppTab.home) {
                HomeScreen(
                    model: home,
                    notifications: notifications,
                    saved: saved,
                    settings: settings,
                    onGoToDiscover: { selection = .discover },
                    onOpenChat: { match in
                        selection = .matches
                        pendingChat = match
                    },
                    onGoToMatches: { selection = .matches },
                    onEditProfile: {
                        selection = .profile
                        profileEditRequested = true
                    }
                )
            } label: {
                Label("Home", systemImage: "house")
                .labelStyle(.iconOnly)
            }
            Tab(value: AppTab.discover) {
                DiscoverScreen(model: discover, saved: saved)
            } label: {
                Label("Discover", systemImage: "safari")
                .labelStyle(.iconOnly)
            }
            Tab(value: AppTab.matches) {
                MatchesScreen(chats: chats, likes: likes, pendingChat: $pendingChat) { selection = .discover }
            } label: {
                Label("Matches", systemImage: "heart")
                .labelStyle(.iconOnly)
            }
            .badge(chats.totalUnread)
            Tab(value: AppTab.agent) {
                ComingSoonScreen(title: "My Agent", systemImage: "sparkles")
            } label: {
                Label("My Agent", systemImage: "sparkles")
                .labelStyle(.iconOnly)
            }
            Tab(value: AppTab.profile) {
                MyProfileScreen(model: profile, settings: settings, editRequested: $profileEditRequested)
            } label: {
                Label("Profile", systemImage: "person.crop.circle")
                .labelStyle(.iconOnly)
            }
        }
        .tint(Palette.accent)
        .sensoryFeedback(.selection, trigger: selection)
        // Home lists profile gaps: back from Profile (maybe edited), fetch it fresh.
        .onChange(of: selection) { old, new in
            if old == .profile && new == .home { Task { await home.refresh() } }
        }
        // The profile screen shows "Why you're seeing…" only when you are in Discovery or Agent mode.
        .environment(\.viewerDatingMode, settings.mode)
        .environment(safety)
        // "Blocked. You won't see Tunde again." Above the tab bar, after the screen has popped.
        .overlay(alignment: .bottom) {
            if let toast = safety.toast {
                UndoToast(verbatim: toast)
                    .padding(.bottom, 72)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Motion.standard, value: safety.toast)
        .task { await settings.load() }
        // "It's a match" covers everything, tab bar included, and fades in (motion.gentle).
        .overlay {
            if let match = discover.match {
                MatchView(match: match, myName: onboarding.firstName, onSayHello: {
                    // Close the match layer, then open the new chat in the Matches tab.
                    discover.match = nil
                    selection = .matches
                    pendingChat = Match(matchId: match.matchId, source: .discover, matchedAt: .now, person: match.person)
                }) {
                    discover.match = nil
                }
                .transition(.opacity)
            }
        }
        .animation(Motion.gentle, value: discover.match)
        // A mutual like adds a match: refresh so the Matches tab is current.
        .onChange(of: discover.match) { _, match in
            if match != nil { Task { await chats.refresh() } }
        }
        // The WebSocket lives while this screen is up and the app is in the foreground.
        .task {
            wireRealtime()
            realtime.start()
            await chats.refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                realtime.start()
                Task {
                    await chats.refresh()
                    await notifications.refreshBadge()
                }
            case .background:
                realtime.stop()
            default:
                break
            }
        }
        .onDisappear { realtime.stop() } // logout, account deleted
    }

    /// Routes server events to the models that care. Set here (not in init) so it always
    /// points at the models this screen keeps.
    private func wireRealtime() {
        chats.onTypingChanged = { [realtime] matchId, isTyping in
            realtime.sendTyping(matchId: matchId, isTyping: isTyping)
        }
        realtime.onEvent = { [chats, notifications, likes, home] event in
            chats.handle(event)
            home.handle(event)
            notifications.handle(event)
            if case .matchNew = event {
                // A pending like became a match: it leaves Your likes.
                Task { await likes.refresh() }
            }
        }
        realtime.onReconnect = { [chats, notifications, home] in
            // Events sent while offline aren't replayed.
            Task {
                await chats.refresh()
                await notifications.refreshBadge()
                await home.refresh()
            }
        }
    }
}
