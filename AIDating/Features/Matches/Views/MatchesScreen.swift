import SwiftUI

/// Matches: a subtitle with counts; a "New matches" carousel led by the Your likes tile,
/// then cards for matches with no messages (zoom from the card); "Messages" rows newest first.
struct MatchesScreen: View {
    let chats: ChatStore
    let likes: LikesModel
    /// Set from "Say hello" on the match screen: opens that chat here.
    @Binding var pendingChat: Match?
    /// Empty state's "Go to Discover".
    var onGoToDiscover: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var zoom
    @State private var path: [MatchesRoute] = []
    @State private var unmatchTarget: Match?

    private var newMatches: [Match] { chats.newMatches }
    /// Newest activity first.
    private var conversations: [ChatConversation] { chats.conversations }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Matches")
                .navigationBarTitleDisplayMode(.large)
                .containerBackground(Palette.background, for: .navigation)
                .navigationDestination(for: MatchesRoute.self) { route in
                    switch route {
                    case .chat(let match):
                        ChatScreen(match: match, store: chats) { path.append(.profile($0)) }
                            .navigationTransition(.zoom(sourceID: match.id, in: zoom))
                    case .profile(let person):
                        ProfileDetailScreen(person: person)
                    case .likes:
                        LikesScreen(model: likes, zoom: zoom) { path.append(.likedProfile($0)) } onOpenChat: { person in
                            Task { await openChat(with: person) }
                        }
                    case .likedProfile(let item):
                        ProfileDetailScreen(person: item.person, onUnlike: {
                            // Pop first (the photo shrinks back), then the tile scales out.
                            path.removeLast()
                            Task {
                                try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 400))
                                await likes.unlike(item)
                            }
                        })
                        .navigationTransition(.zoom(sourceID: item.id, in: zoom))
                    }
                }
                .tabBarAfterDetail(isDetailShown: !path.isEmpty)
        }
        // Refresh every time the tab appears (the list may have changed elsewhere).
        .task {
            await chats.refresh()
            await likes.refresh()
        }
        .alert(
            "Unmatch \(unmatchTarget?.person.displayName ?? "")?",
            isPresented: Binding(get: { unmatchTarget != nil }, set: { if !$0 { unmatchTarget = nil } }),
            presenting: unmatchTarget
        ) { match in
            Button("Cancel", role: .cancel) {}
            Button("Unmatch", role: .destructive) { Task { _ = await chats.unmatch(match.matchId) } }
        } message: { _ in
            Text("This chat will disappear for both of you, and you can't match again.")
        }
        .onChange(of: pendingChat, initial: true) { _, match in
            guard let match else { return }
            pendingChat = nil
            path = [.chat(match)]
        }
    }

    @ViewBuilder
    private var content: some View {
        switch chats.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load matches", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await chats.refresh() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if newMatches.isEmpty && conversations.isEmpty && likes.total == 0 {
                ContentUnavailableView {
                    Label {
                        Text("No matches yet").font(.editorialTitle)
                    } icon: {
                        Image(systemName: "heart")
                    }
                } description: {
                    Text("When you and someone both like each other, they'll appear here.")
                } actions: {
                    Button("Go to Discover", action: onGoToDiscover)
                        .primaryButtonStyle()
                }
                .foregroundStyle(Palette.labelPrimary)
                .transition(.opacity)
            } else {
                list
            }
        }
    }

    // MARK: List

    private var subtitle: String? {
        let unread = conversations.filter { $0.unreadCount > 0 }.count
        var parts: [String] = []
        // Inflection only runs through AttributedString ("1 new match", "2 new matches").
        if !newMatches.isEmpty {
            parts.append(String(AttributedString(localized: "^[\(newMatches.count) new match](inflect: true)").characters))
        }
        if unread > 0 {
            parts.append(String(AttributedString(localized: "^[\(unread) unread message](inflect: true)").characters))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space24) {
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Palette.labelSecondary)
                        .padding(.horizontal, Metrics.marginSide)
                }
                if likes.total > 0 || !newMatches.isEmpty { carousel }
                if !conversations.isEmpty { messagesSection }
            }
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: conversations.map(\.matchId))
        }
        .softScrollEdges()
        .refreshable {
            await chats.refresh()
            await likes.refresh()
        }
    }

    private var carousel: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("New matches")
            ScrollView(.horizontal) {
                LazyHStack(spacing: 10) {
                    if likes.total > 0 {
                        NavigationLink(value: MatchesRoute.likes) {
                            LikesTile(count: likes.total, newest: likes.likes.first?.person)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                    }
                    ForEach(newMatches) { match in
                        NavigationLink(value: MatchesRoute.chat(match)) {
                            NewMatchCard(match: match, isUnopened: !chats.wasOpened(match.matchId))
                                .matchedTransitionSource(id: match.id, in: zoom)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                        // A new match fades and scales in from 0.9 (motion.standard).
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, Metrics.marginSide)
            }
            .scrollIndicators(.hidden)
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: newMatches)
        }
    }

    private var messagesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Messages")
            VStack(spacing: 0) {
                ForEach(Array(conversations.enumerated()), id: \.element.id) { index, conversation in
                    let match = conversation.match
                    NavigationLink(value: MatchesRoute.chat(match)) {
                        MessageRow(
                            person: conversation.person,
                            lastMessage: chats.lastMessage(match.matchId) ?? conversation.lastMessage,
                            isUnread: conversation.unreadCount > 0,
                            isYourTurn: chats.isYourTurn(match.matchId)
                        )
                        .matchedTransitionSource(id: match.id, in: zoom)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("View profile", systemImage: "person.crop.circle") { path.append(.profile(conversation.person)) }
                        Button("Unmatch", systemImage: "heart.slash", role: .destructive) { unmatchTarget = match }
                    }
                    if index < conversations.count - 1 {
                        Divider().overlay(Palette.separator).padding(.leading, 84)
                    }
                }
            }
            .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
            .padding(.horizontal, Metrics.marginSide)
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Palette.labelPrimary)
            .padding(.horizontal, Metrics.marginSide)
            .accessibilityAddTraits(.isHeader)
    }

    /// "Open chat" after an unlike lost the race: refresh, then open that match's chat.
    private func openChat(with person: PersonCard) async {
        await chats.refresh()
        if let match = newMatches.first(where: { $0.person.userId == person.userId })
            ?? conversations.first(where: { $0.person.userId == person.userId })?.match {
            path = [.chat(match)]
        }
    }
}
