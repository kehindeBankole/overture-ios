import Foundation
import Observation

/// The one WebSocket while the app is in the foreground (`ws(s)://<host>/ws`, Bearer in the
/// handshake). Server → app, plus `typing` app → server. Reconnects with backoff (1, 2, 5 s… max 30 s) with a
/// fresh token; after reconnecting, `onReconnect` refetches, because missed events aren't
/// replayed. Closed in the background.
@Observable
final class RealtimeClient {
    private(set) var isConnected = false

    /// Every decoded event, on the main actor. Set by the owner.
    var onEvent: ((RealtimeEvent) -> Void)?
    /// After a reconnect (not the first connect): refetch lists.
    var onReconnect: (() -> Void)?

    private let url: URL
    private let sessionManager: SessionManager
    private var task: URLSessionWebSocketTask?
    private var loop: Task<Void, Never>?
    private var hasConnectedBefore = false
    private static let backoff: [Double] = [1, 2, 5, 10, 20, 30]

    init(baseURL: URL, sessionManager: SessionManager) {
        var components = URLComponents(url: baseURL.appending(path: "ws"), resolvingAgainstBaseURL: false)!
        components.scheme = components.scheme == "https" ? "wss" : "ws"
        url = components.url!
        self.sessionManager = sessionManager
    }

    /// Foreground: connect and keep reconnecting until `stop()`.
    func start() {
        guard loop == nil else { return }
        loop = Task { await run() }
    }

    /// Background or logout.
    func stop() {
        loop?.cancel()
        loop = nil
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        isConnected = false
    }

    private func run() async {
        var attempt = 0
        while !Task.isCancelled {
            if await connectAndReceive() { attempt = 0 }
            guard !Task.isCancelled else { break }
            let delay = Self.backoff[min(attempt, Self.backoff.count - 1)]
            attempt += 1
            try? await Task.sleep(for: .seconds(delay))
        }
    }

    /// One connection until it closes. True when it opened (so the backoff resets).
    private func connectAndReceive() async -> Bool {
        guard let token = try? await sessionManager.validAccessToken() else { return false }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let socket = URLSession.shared.webSocketTask(with: request)
        task = socket
        socket.resume()

        // A ping answered means the handshake succeeded (the server may stay quiet for a while).
        guard await Self.ping(socket) else {
            socket.cancel()
            return false
        }
        markConnected()
        do {
            while !Task.isCancelled {
                handle(try await socket.receive())
            }
        } catch {
            // Closed or failed: the run loop reconnects with backoff.
        }
        isConnected = false
        socket.cancel()
        return true
    }

    nonisolated private static func ping(_ socket: URLSessionWebSocketTask) async -> Bool {
        await withCheckedContinuation { continuation in
            socket.sendPing { error in continuation.resume(returning: error == nil) }
        }
    }

    /// The only event the app sends. Dropped while disconnected (typing is never stored).
    func sendTyping(matchId: String, isTyping: Bool) {
        guard isConnected, let task,
              let data = try? JSONEncoder().encode(TypingMessage(data: .init(matchId: matchId, isTyping: isTyping))),
              let text = String(data: data, encoding: .utf8) else { return }
        task.send(.string(text)) { _ in }
    }

    private nonisolated struct TypingMessage: Encodable {
        nonisolated struct Payload: Encodable { let matchId: String; let isTyping: Bool }
        var event = "typing"
        let data: Payload
    }

    private func markConnected() {
        isConnected = true
        if hasConnectedBefore { onReconnect?() }
        hasConnectedBefore = true
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) {
        let data: Data
        switch message {
        case .string(let text): data = Data(text.utf8)
        case .data(let raw): data = raw
        @unknown default: return
        }
        if let event = RealtimeEvent.decode(data) {
            onEvent?(event)
        }
    }
}
