import Foundation
import Synchronization
import Testing
@testable import AIDating

struct SessionManagerTests {
    nonisolated private static let old = AuthTokens(accessToken: "a1", refreshToken: "r1", expiresAt: .now.addingTimeInterval(900))
    nonisolated private static let new = AuthTokens(accessToken: "a2", refreshToken: "r2", expiresAt: .now.addingTimeInterval(900))

    @Test func concurrentRefreshesSpendTheRefreshTokenOnce() async throws {
        let calls = Mutex(0)
        let manager = SessionManager(store: InMemoryTokenStore(Self.old))
        await manager.setRefresher { token in
            calls.withLock { $0 += 1 }
            #expect(token == "r1")
            try await Task.sleep(for: .milliseconds(50))
            return Self.new
        }
        async let first = manager.refresh(rejecting: "a1")
        async let second = manager.refresh(rejecting: "a1")
        async let third = manager.refresh(rejecting: "a1")
        let results = try await [first, second, third]
        #expect(results.allSatisfy { $0 == Self.new })
        #expect(calls.withLock { $0 } == 1)
    }

    @Test func staleRejectionReturnsAlreadyRefreshedTokens() async throws {
        let manager = SessionManager(store: InMemoryTokenStore(Self.new))
        await manager.setRefresher { _ in
            Issue.record("Should not refresh")
            return Self.new
        }
        let tokens = try await manager.refresh(rejecting: "a1")
        #expect(tokens == Self.new)
    }

    @Test func failedRefreshSignsOutAndClearsTheStore() async {
        let store = InMemoryTokenStore(Self.old)
        let manager = SessionManager(store: store)
        await manager.setRefresher { _ in throw APIError(statusCode: 401, code: .unauthorized) }
        await #expect(throws: APIError.sessionExpired) {
            _ = try await manager.refresh(rejecting: "a1")
        }
        #expect(await !manager.hasSession)
        #expect(store.load() == nil)
    }

    @Test func rateLimitedRefreshKeepsTheSession() async {
        let store = InMemoryTokenStore(Self.old)
        let manager = SessionManager(store: store)
        await manager.setRefresher { _ in throw APIError(statusCode: 429, code: .tooManyRequests) }
        await #expect(throws: APIError.self) {
            _ = try await manager.refresh(rejecting: "a1")
        }
        #expect(await manager.hasSession)
        #expect(store.load() != nil)
    }

    @Test func offlineRefreshKeepsTheSession() async {
        let manager = SessionManager(store: InMemoryTokenStore(Self.old))
        await manager.setRefresher { _ in throw URLError(.notConnectedToInternet) }
        await #expect(throws: URLError.self) {
            _ = try await manager.refresh(rejecting: "a1")
        }
        #expect(await manager.hasSession)
    }

    @Test func expiringTokenRefreshesBeforeUse() async throws {
        let expiring = AuthTokens(accessToken: "a1", refreshToken: "r1", expiresAt: .now.addingTimeInterval(5))
        let manager = SessionManager(store: InMemoryTokenStore(expiring))
        await manager.setRefresher { _ in Self.new }
        #expect(try await manager.validAccessToken() == "a2")
    }
}
