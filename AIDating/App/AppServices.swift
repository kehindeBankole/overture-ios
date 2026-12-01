import Foundation

/// Builds the live services. The backend is the only data source.
/// - `-resetSession`: forget the stored session (Keychain tokens included) and start at Welcome.
/// - API base URL: `API_BASE_URL` env var, else the `APIBaseURL` Info.plist value (build setting).
struct AppServices {
    let profile: any ProfileService
    let auth: any AuthService
    let datingSettings: any DatingSettingsService
    let me: any MeService
    let discover: any DiscoverService
    let photos: any PhotosService
    let account: any AccountService
    let profileOptions: any ProfileOptionsService
    let notifications: any NotificationsService
    let chat: any ChatService
    let home: any HomeService
    let safety: any SafetyService
    /// The WebSocket used while the app is in the foreground.
    let realtime: RealtimeClient

    static func make(processInfo: ProcessInfo = .processInfo) async -> AppServices {
        let arguments = processInfo.arguments
        FreshInstallGuard.run()
        if arguments.contains("-resetSession") {
            LiveAuthService.resetStored()
        }

        // Order: API_BASE_URL env var (scheme) → Info.plist APIBaseURL (build setting) → localhost.
        // A phone can't use localhost (that's the phone), so Debug points at the Mac's Bonjour name.
        let plistURL = (Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String)
            .flatMap { $0.isEmpty ? nil : URL(string: $0) }
        let base = processInfo.environment["API_BASE_URL"].flatMap(URL.init(string:))
            ?? plistURL
            ?? URL(string: "http://localhost:3000")!
        let sessionManager = SessionManager(store: KeychainTokenStore())
        let auth = LiveAuthService(client: APIClient(baseURL: base), sessionManager: sessionManager)
        await auth.installRefresher()
        let authorized = APIClient(baseURL: base, sessionManager: sessionManager)
        return AppServices(
            profile: LiveProfileService(client: authorized),
            auth: auth,
            datingSettings: LiveDatingSettingsService(client: authorized),
            me: LiveMeService(client: authorized),
            discover: LiveDiscoverService(client: authorized),
            photos: LivePhotosService(client: authorized),
            account: LiveAccountService(client: authorized, sessionManager: sessionManager),
            profileOptions: LiveProfileOptionsService(client: authorized),
            notifications: LiveNotificationsService(client: authorized),
            chat: LiveChatService(client: authorized),
            home: LiveHomeService(client: authorized),
            safety: LiveSafetyService(client: authorized),
            realtime: RealtimeClient(baseURL: base, sessionManager: sessionManager)
        )
    }
}
