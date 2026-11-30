import Foundation
import Observation

/// Home. Refreshes on pull, on tab appear when older than 60 s, and on
/// `match.new` / `message.new` / `unread.changed`.
@Observable
final class HomeModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    static let staleAfter: TimeInterval = 60

    private(set) var phase: Phase = .loading
    private(set) var data: HomeData?
    private var fetchedAt: Date?
    private var isFetching = false

    private let service: any HomeService
    private let onOnboardingIncomplete: () -> Void
    private let onSessionExpired: () -> Void

    init(
        service: any HomeService,
        onOnboardingIncomplete: @escaping () -> Void = {},
        onSessionExpired: @escaping () -> Void = {}
    ) {
        self.service = service
        self.onOnboardingIncomplete = onOnboardingIncomplete
        self.onSessionExpired = onSessionExpired
    }

    /// Tab appear: only if never loaded or older than 60 s.
    func refreshIfStale() async {
        if let fetchedAt, Date.now.timeIntervalSince(fetchedAt) < Self.staleAfter { return }
        await refresh()
    }

    func refresh() async {
        guard !isFetching else { return }
        isFetching = true
        defer { isFetching = false }
        if phase == .failed { phase = .loading }
        do {
            data = try await service.fetchHome()
            fetchedAt = .now
            phase = .ready
        } catch let error as APIError where error.code == .onboardingIncomplete {
            onOnboardingIncomplete()
        } catch let error as APIError where error.code == .unauthorized {
            onSessionExpired()
        } catch {
            if data == nil { phase = .failed }
        }
    }

    func handle(_ event: RealtimeEvent) {
        switch event {
        case .matchNew, .messageNew, .unreadChanged:
            Task { await refresh() }
        default:
            break
        }
    }

    /// "Good morning/afternoon/evening": 5–12, 12–17, 17–5, local time.
    static func greeting(at date: Date = .now, calendar: Calendar = .current) -> Greeting {
        switch calendar.component(.hour, from: date) {
        case 5..<12: .morning
        case 12..<17: .afternoon
        default: .evening
        }
    }

    enum Greeting: Equatable {
        case morning, afternoon, evening
    }
}
