import Foundation

/// Which backend this build talks to, from the `APP_ENVIRONMENT` build setting:
/// "Local" (Debug), "Staging" (Staging, TestFlight testers), empty for Release (production).
nonisolated enum AppEnvironment {
    /// nil in production builds, so nothing is shown there.
    static func name(bundle: Bundle = .main) -> String? {
        guard let raw = bundle.object(forInfoDictionaryKey: "AppEnvironment") as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// "Staging · 0.1 (1)" for the Settings footer; nil in production.
    static func label(bundle: Bundle = .main) -> String? {
        guard let name = name(bundle: bundle) else { return nil }
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(name) · \(version) (\(build))"
    }
}
