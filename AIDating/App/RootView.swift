import SwiftUI

/// Builds the services, then switches between launch, onboarding, the under-18 block and the
/// main tab bar.
struct RootView: View {
    @State private var model: OnboardingModel?
    @State private var services: AppServices?
    @State private var optionsStore: ProfileOptionsStore?
    @State private var isLaunching = true
    /// True when Welcome is the first screen after launch, so it plays the wordmark handoff.
    @State private var playIntro = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if isLaunching || model == nil {
                SplashView()
                    .transition(.opacity)
            } else if let model {
                content(for: model)
                    .environment(model)
            }
        }
        // Paint the app background under everything, including the keyboard's region, so the
        // area behind the (translucent, rounded) keyboard is never the system window color.
        .background { Palette.background.ignoresSafeArea() }
        .dismissesKeyboardOnTapOutside()
        .animation(Motion.reduced(model?.outcome == .finished ? Motion.gentle : Motion.standard, reduceMotion), value: model?.outcome)
        .animation(reduceMotion ? .linear(duration: 0.15) : .easeInOut(duration: 0.3), value: isLaunching)
        // The splash is always dark, so the status bar uses light content while it shows.
        .preferredColorScheme(isLaunching ? .dark : nil)
        .task { await launch() }
    }

    @ViewBuilder
    private func content(for model: OnboardingModel) -> some View {
        switch model.outcome {
        case .inProgress:
            OnboardingFlowView(playIntro: playIntro)
                .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 0.98).combined(with: .opacity)))
        case .blockedUnderAge:
            UnderAgeScreen(onClose: restart)
                .transition(.opacity)
        case .finished:
            MainTabView(home: makeHomeModel(onboarding: model), discover: makeDiscoverModel(onboarding: model), chats: makeChatStore(onboarding: model), realtime: services!.realtime, profile: makeProfileModel(onboarding: model), settings: makeSettingsModel(onboarding: model), saved: makeSavedModel(onboarding: model), likes: makeLikesModel(onboarding: model), notifications: makeNotificationsModel(onboarding: model), safety: makeSafetyModel(onboarding: model))
                .environment(optionsStore!)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 12)))
        }
    }

    /// Shows the splash while `GET /me` restores the session: until it returns, at most 2 s.
    /// If /me is slower, the next screen shows anyway and the model routes when it lands.
    private func launch() async {
        let services = await AppServices.make()
        self.services = services
        optionsStore = ProfileOptionsStore(service: services.profileOptions)
        let model = OnboardingModel(service: services.profile, auth: services.auth, datingSettings: services.datingSettings, me: services.me, photos: services.photos)
        self.model = model
        let load = Task { await model.load() }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await load.value }
            group.addTask { try? await Task.sleep(for: .seconds(2)) }
            await group.next()
            group.cancelAll()
        }
        // The splash cross-fades into Welcome, so the wordmark handoff never plays after launch.
        playIntro = false
        isLaunching = false
    }

    /// A fresh feed for whoever is logged in now. Discover hands back to onboarding when the
    /// server says setup isn't done (403), and to Welcome when the session can't be refreshed.
    private func makeDiscoverModel(onboarding: OnboardingModel) -> DiscoverModel {
        DiscoverModel(
            service: services!.discover,
            onOnboardingIncomplete: { Task { await onboarding.resumeOnboarding() } },
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeHomeModel(onboarding: OnboardingModel) -> HomeModel {
        HomeModel(
            service: services!.home,
            onOnboardingIncomplete: { Task { await onboarding.resumeOnboarding() } },
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeSavedModel(onboarding: OnboardingModel) -> SavedModel {
        SavedModel(
            service: services!.discover,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeNotificationsModel(onboarding: OnboardingModel) -> NotificationsModel {
        NotificationsModel(
            service: services!.notifications,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeLikesModel(onboarding: OnboardingModel) -> LikesModel {
        LikesModel(
            service: services!.discover,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeSafetyModel(onboarding: OnboardingModel) -> SafetyModel {
        SafetyModel(
            service: services!.safety,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeChatStore(onboarding: OnboardingModel) -> ChatStore {
        ChatStore(
            service: services!.chat,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeProfileModel(onboarding: OnboardingModel) -> ProfileModel {
        ProfileModel(
            me: services!.me,
            profile: services!.profile,
            photos: services!.photos,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } }
        )
    }

    private func makeSettingsModel(onboarding: OnboardingModel) -> SettingsModel {
        SettingsModel(
            datingSettings: services!.datingSettings,
            account: services!.account,
            onSessionExpired: { Task { await onboarding.endExpiredSession() } },
            // The server already ended the session: clear it locally and fade to Welcome.
            onAccountDeleted: { Task { await onboarding.logOutToWelcome() } }
        )
    }

    /// The server deleted the under-18 profile and the account is blocked. Start over at Welcome.
    private func restart() {
        Task {
            await model?.signOut()
            isLaunching = true
            model = nil
            await launch()
        }
    }
}
