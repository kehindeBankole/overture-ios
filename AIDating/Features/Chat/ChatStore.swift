import Foundation
import Observation

/// Chats, shared by the Matches tab and the chat screens: new matches, conversations, each
/// chat's messages, unread counts. Live over the API, kept current by `RealtimeEvent`s.
@Observable
final class ChatStore {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    static let maxLength = 1000
    /// The composer counter shows from here on.
    static let counterThreshold = 900

    private(set) var phase: Phase = .loading
    /// Matched, nothing sent yet (the carousel).
    private(set) var newMatches: [Match] = []
    /// Newest activity first.
    private(set) var conversations: [ChatConversation] = []
    /// The Matches tab badge.
    private(set) var totalUnread = 0
    /// Each chat's messages, oldest first.
    private(set) var messages: [String: [ChatMessage]] = [:]
    /// Unmatched (here or by the other person): open chats pop, rows disappear.
    private(set) var removedMatchIds: Set<String> = []
    /// New matches whose chat has been opened (the carousel's accent dot goes away).
    private(set) var openedMatchIds: Set<String> = []
    private var olderCursors: [String: String] = [:]
    private var openMatchId: String?

    /// A brand-new match arrived (`match.new`): Discover/Home may want to know. Set by the owner.
    var onMatchesChanged: (() -> Void)?

    private let service: any ChatService
    private let onSessionExpired: () -> Void

    init(service: any ChatService, onSessionExpired: @escaping () -> Void = {}) {
        self.service = service
        self.onSessionExpired = onSessionExpired
    }

    // MARK: Lists

    func refresh() async {
        if phase == .failed { phase = .loading }
        do {
            let response = try await service.fetchConversations()
            newMatches = response.newMatches
                .filter { !removedMatchIds.contains($0.matchId) }
                .map { Match(matchId: $0.matchId, source: .discover, matchedAt: $0.matchedAt, person: $0.person) }
            conversations = response.conversations
                .filter { !removedMatchIds.contains($0.matchId) }
                .map { ChatConversation(matchId: $0.matchId, person: $0.person, lastMessage: ChatMessage($0.lastMessage), unreadCount: $0.unreadCount) }
            totalUnread = response.totalUnread
            phase = .ready
        } catch {
            if handleSessionExpiry(error) { return }
            if phase != .ready { phase = .failed }
        }
    }

    func markOpened(_ matchId: String) { openedMatchIds.insert(matchId) }
    func wasOpened(_ matchId: String) -> Bool { openedMatchIds.contains(matchId) }
    func hasMessages(_ matchId: String) -> Bool { !(messages[matchId] ?? []).isEmpty || conversation(matchId) != nil }
    func lastMessage(_ matchId: String) -> ChatMessage? { messages[matchId]?.last ?? conversation(matchId)?.lastMessage }
    func isUnread(_ matchId: String) -> Bool { (conversation(matchId)?.unreadCount ?? 0) > 0 }
    /// Their last message, already read: "Your turn".
    func isYourTurn(_ matchId: String) -> Bool {
        guard let last = lastMessage(matchId) else { return false }
        return !last.fromMe && !isUnread(matchId)
    }

    // MARK: A chat

    func messages(for matchId: String) -> [ChatMessage] { messages[matchId] ?? [] }
    func hasOlder(_ matchId: String) -> Bool { olderCursors[matchId] != nil }

    /// Chats where the other person is typing (`typing` events).
    private(set) var typingMatchIds: Set<String> = []
    func isTyping(_ matchId: String) -> Bool { typingMatchIds.contains(matchId) }

    /// Sends my `typing` state over the WebSocket. Set by the owner.
    var onTypingChanged: ((_ matchId: String, _ isTyping: Bool) -> Void)?
    private var myTyping: (matchId: String, sentAt: Date)?
    private var typingStopTask: Task<Void, Never>?
    static let typingRepeat: TimeInterval = 3
    static let typingIdle: Duration = .seconds(4)

    /// The composer changed: `typing` true when typing starts and again every 3 s; false
    /// when the field is cleared or there's no keystroke for 4 s.
    func draftChanged(_ text: String, in matchId: String) {
        typingStopTask?.cancel()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            stopTyping()
            return
        }
        if myTyping?.matchId != matchId || Date.now.timeIntervalSince(myTyping?.sentAt ?? .distantPast) >= Self.typingRepeat {
            myTyping = (matchId, .now)
            onTypingChanged?(matchId, true)
        }
        typingStopTask = Task { [weak self] in
            try? await Task.sleep(for: Self.typingIdle)
            if !Task.isCancelled { self?.stopTyping() }
        }
    }

    /// Sends `typing` false if I was typing (on clear, send, idle or leaving the chat).
    func stopTyping() {
        typingStopTask?.cancel()
        guard let typing = myTyping else { return }
        myTyping = nil
        onTypingChanged?(typing.matchId, false)
    }

    /// The chat is on screen: load the latest page and mark it read.
    func open(_ matchId: String) async {
        openMatchId = matchId
        markOpened(matchId)
        do {
            let page = try await service.fetchMessages(matchId, before: nil)
            let loaded = page.messages.reversed().map(ChatMessage.init)
            // Keep any of mine still sending or failed (not on the server yet).
            let pending = messages(for: matchId).filter { $0.status != .sent }
            messages[matchId] = loaded + pending.filter { mine in !loaded.contains { $0.clientMessageId == mine.clientMessageId } }
            olderCursors[matchId] = page.nextCursor
        } catch {
            if handleRemoved(error, matchId) || handleSessionExpiry(error) { return }
        }
        await markRead(matchId)
    }

    func close(_ matchId: String) {
        if openMatchId == matchId { openMatchId = nil }
        stopTyping()
    }

    func loadOlder(_ matchId: String) async {
        guard let cursor = olderCursors[matchId] else { return }
        olderCursors[matchId] = nil // one request at a time
        do {
            let page = try await service.fetchMessages(matchId, before: cursor)
            messages[matchId] = page.messages.reversed().map(ChatMessage.init) + messages(for: matchId)
            olderCursors[matchId] = page.nextCursor
        } catch {
            olderCursors[matchId] = cursor
            _ = handleRemoved(error, matchId) || handleSessionExpiry(error)
        }
    }

    /// Optimistic: the bubble shows at once (60 %), then becomes the server's message.
    /// `replyingTo` must already be on the server (it needs its id).
    func send(_ text: String, in match: Match, replyingTo original: ChatMessage? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // The server ends my typing state when the message lands; just forget it here.
        typingStopTask?.cancel()
        myTyping = nil
        let quote = original.flatMap { original in
            original.serverId.map { ReplyPreview(messageId: $0, fromMe: original.fromMe, text: String(original.text.prefix(100))) }
        }
        let message = ChatMessage(clientMessageId: UUID(), text: String(trimmed.prefix(Self.maxLength)),
                                  fromMe: true, sentAt: .now, status: .sending, replyTo: quote)
        messages[match.matchId, default: []].append(message)
        promoteToConversation(match, last: message)
        Task { await deliver(message, in: match.matchId) }
    }

    /// "Tap to try again": the same `clientMessageId`.
    func retry(_ message: ChatMessage, in matchId: String) {
        update(message.id, in: matchId) { $0.status = .sending }
        Task { await deliver(message, in: matchId) }
    }

    /// Tapback: shows at once, then the server's list; reverts if it fails.
    func react(_ tapback: Tapback, to message: ChatMessage, in matchId: String) async {
        guard let serverId = message.serverId else { return }
        let before = message.reactions
        update(message.id, in: matchId) { $0.reactions = MessageReaction.toggling(tapback, in: before) }
        do {
            let reactions = try await service.react(matchId, messageId: serverId, reaction: tapback)
            update(message.id, in: matchId) { $0.reactions = reactions }
        } catch {
            if handleRemoved(error, matchId) || handleSessionExpiry(error) { return }
            update(message.id, in: matchId) { $0.reactions = before }
        }
    }

    /// Unmatch: hidden for both people at once, and they can never match again.
    func unmatch(_ matchId: String) async -> Bool {
        do {
            try await service.unmatch(matchId)
            remove(matchId)
            return true
        } catch {
            if handleRemoved(error, matchId) { return true }
            _ = handleSessionExpiry(error)
            return false
        }
    }

    /// Blocked or reported: the match ends, so its card, row and chat go (an open chat closes).
    func removePerson(_ userId: String) {
        let matchIds = newMatches.filter { $0.person.userId == userId }.map(\.matchId)
            + conversations.filter { $0.person.userId == userId }.map(\.matchId)
        matchIds.forEach(remove)
        hiddenMatchIds[userId, default: []].formUnion(matchIds)
    }

    /// The block didn't go through: let their match back in, then reload.
    func restorePerson(_ userId: String) async {
        guard let matchIds = hiddenMatchIds.removeValue(forKey: userId) else { return }
        removedMatchIds.subtract(matchIds)
        await refresh()
    }

    /// Matches hidden by a block, by person, in case the block fails.
    private var hiddenMatchIds: [String: Set<String>] = [:]

    // MARK: Real-time

    func handle(_ event: RealtimeEvent) {
        switch event {
        case .messageNew(let matchId, let serverMessage):
            receive(serverMessage, in: matchId)
        case .unreadChanged(let total):
            totalUnread = total
        case .matchNew:
            Task { await refresh() }
            onMatchesChanged?()
        case .matchRemoved(let matchId):
            remove(matchId)
        case .messageReaction(let matchId, let messageId, let reactions):
            if let message = messages[matchId]?.first(where: { $0.serverId == messageId }) {
                update(message.id, in: matchId) { $0.reactions = reactions }
            }
        case .typing(let matchId, let isTyping):
            if isTyping { typingMatchIds.insert(matchId) } else { typingMatchIds.remove(matchId) }
        case .notificationNew, .notificationsChanged:
            break
        }
    }

    // MARK: Private

    private func deliver(_ message: ChatMessage, in matchId: String) async {
        guard let clientId = message.clientMessageId else { return }
        do {
            let confirmed = try await service.send(matchId, clientMessageId: clientId, text: message.text,
                                                   replyToMessageId: message.replyTo?.messageId)
            update(message.id, in: matchId) {
                $0.serverId = confirmed.id
                $0.status = .sent
                $0.replyTo = confirmed.replyTo ?? $0.replyTo
            }
            if let last = messages[matchId]?.last { setLast(last, for: matchId, unread: nil) }
        } catch {
            if handleRemoved(error, matchId) || handleSessionExpiry(error) { return }
            update(message.id, in: matchId) { $0.status = .failed }
        }
    }

    /// `message.new`: mine from another device (or this one) reconcile by clientMessageId;
    /// theirs append, and count as unread unless the chat is open (then mark read).
    private func receive(_ serverMessage: ServerMessage, in matchId: String) {
        let incoming = ChatMessage(serverMessage)
        if !serverMessage.fromMe { typingMatchIds.remove(matchId) }
        var list = messages[matchId] ?? []
        if let clientId = serverMessage.clientMessageId, let index = list.firstIndex(where: { $0.clientMessageId == clientId }) {
            list[index].serverId = serverMessage.id
            list[index].status = .sent
        } else if !list.contains(where: { $0.serverId == serverMessage.id }) {
            list.append(incoming)
        }
        messages[matchId] = list

        let isOpen = openMatchId == matchId
        if let match = newMatches.first(where: { $0.matchId == matchId }) {
            promoteToConversation(match, last: incoming)
        }
        if conversation(matchId) == nil {
            // A chat we haven't loaded yet: refetch the lists.
            Task { await refresh() }
        } else {
            let addsUnread = !serverMessage.fromMe && !isOpen
            setLast(incoming, for: matchId, unread: addsUnread ? (conversation(matchId)?.unreadCount ?? 0) + 1 : nil)
        }
        if isOpen && !serverMessage.fromMe {
            Task { await markRead(matchId) }
        }
    }

    private func markRead(_ matchId: String) async {
        guard let index = conversations.firstIndex(where: { $0.matchId == matchId }) else {
            try? await service.markRead(matchId)
            return
        }
        let unread = conversations[index].unreadCount
        conversations[index].unreadCount = 0
        totalUnread = max(0, totalUnread - unread)
        try? await service.markRead(matchId)
    }

    /// After the first message the match moves from New matches to the top of Messages.
    private func promoteToConversation(_ match: Match, last: ChatMessage) {
        newMatches.removeAll { $0.matchId == match.matchId }
        if conversation(match.matchId) == nil {
            conversations.insert(ChatConversation(matchId: match.matchId, person: match.person, lastMessage: last, unreadCount: 0), at: 0)
        } else {
            setLast(last, for: match.matchId, unread: nil)
        }
    }

    /// Updates the row's last message and moves it to the top.
    private func setLast(_ message: ChatMessage, for matchId: String, unread: Int?) {
        guard let index = conversations.firstIndex(where: { $0.matchId == matchId }) else { return }
        var row = conversations.remove(at: index)
        row.lastMessage = message
        if let unread {
            totalUnread += unread - row.unreadCount
            row.unreadCount = unread
        }
        conversations.insert(row, at: 0)
    }

    private func conversation(_ matchId: String) -> ChatConversation? {
        conversations.first { $0.matchId == matchId }
    }

    private func update(_ id: String, in matchId: String, _ change: (inout ChatMessage) -> Void) {
        guard let index = messages[matchId]?.firstIndex(where: { $0.id == id }) else { return }
        change(&messages[matchId]![index])
    }

    private func remove(_ matchId: String) {
        removedMatchIds.insert(matchId)
        newMatches.removeAll { $0.matchId == matchId }
        if let row = conversation(matchId) { totalUnread = max(0, totalUnread - row.unreadCount) }
        conversations.removeAll { $0.matchId == matchId }
        messages[matchId] = nil
    }

    /// 404 on a chat endpoint: not your match any more.
    private func handleRemoved(_ error: any Error, _ matchId: String) -> Bool {
        guard let error = error as? APIError, error.code == .notFound else { return false }
        remove(matchId)
        return true
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
