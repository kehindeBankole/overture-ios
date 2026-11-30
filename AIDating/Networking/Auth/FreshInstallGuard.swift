import Foundation

/// iOS keeps Keychain items after an app is deleted, so a reinstall would silently log back in
/// as the previous user. UserDefaults *is* wiped on delete: if our marker is missing, this is a
/// fresh install, so clear any leftover tokens before anything reads them.
nonisolated enum FreshInstallGuard {
    static let markerKey = "app.hasLaunchedBefore"

    /// Returns true when leftover tokens were cleared.
    @discardableResult
    static func run(defaults: UserDefaults = .standard, tokens: any TokenStore = KeychainTokenStore()) -> Bool {
        guard !defaults.bool(forKey: markerKey) else { return false }
        defaults.set(true, forKey: markerKey)
        guard tokens.load() != nil else { return false }
        tokens.clear()
        return true
    }
}
