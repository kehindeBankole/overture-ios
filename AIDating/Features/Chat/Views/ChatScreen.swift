import SwiftUI

/// A chat. A new match opens on the intro with starters. After the first message the starters
/// fade out and the chat shows iMessage-style bubbles: grouped, tailed, time headers, swipe
/// left for times, long-press for the message menu.
/// Nav: avatar and name (tap → profile) and a "…" menu (View profile · Unmatch · Report · Block).
/// Loads the latest page on open and marks it read; older pages load at the top; incoming
/// messages arrive over the WebSocket (a "New message" pill when scrolled up).
struct ChatScreen: View {
    let match: Match
    let store: ChatStore
    let onViewProfile: (PersonCard) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(ProfileOptionsStore.self) private var optionsStore
    @FocusState private var isComposing: Bool
    @State private var draft = ""
    @State private var full: PersonCard?
    @State private var sentCount = 0
    @State private var starterTaps = 0
    @State private var isConfirmingUnmatch = false
    @State private var scrollPosition = ScrollPosition(edge: .bottom)
    @State private var isNearBottom = true
    @State private var hasNewBelow = false
    @State private var transcriptWidth: CGFloat = 0
    /// Swipe left across the transcript: 0…64 pt, springs back on release.
    @State private var reveal: CGFloat = 0
    @State private var focused: FocusedMessage?
    @State private var longPresses = 0
    @State private var isShowingCopied = false
    @State private var replyingTo: ChatMessage?
    @State private var flashedId: String?
    @State private var reactions = 0
    @State private var safetyRequest: SafetyRequest?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct FocusedMessage: Equatable {
        let row: ChatRow
        let frame: CGRect
    }

    private var person: PersonCard { full ?? match.person }
    private var messages: [ChatMessage] { store.messages(for: match.matchId) }
    private var isNewMatch: Bool { messages.isEmpty }
    private var rows: [ChatRow] { ChatTranscript.rows(messages) }
    private var maxBubbleWidth: CGFloat { max(transcriptWidth * 0.75, 120) }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if isNewMatch {
                    ChatIntroView(
                        person: person,
                        matchedAt: match.matchedAt == .distantPast ? .now : match.matchedAt,
                        starters: ChatStarters.make(for: person, options: optionsStore.options)
                    ) { starter in
                        // Fills the composer and focuses it; never sends by itself.
                        draft = starter
                        isComposing = true
                        starterTaps += 1
                    }
                    .padding(.top, Metrics.space24)
                    .transition(.opacity)
                } else {
                    if store.hasOlder(match.matchId) {
                        ProgressView()
                            .padding(.vertical, Metrics.space8)
                            .task { await store.loadOlder(match.matchId) }
                    } else if match.matchedAt != .distantPast {
                        Text("You matched on \(match.matchedAt.formatted(.dateTime.day().month(.abbreviated))).")
                            .font(.footnote)
                            .foregroundStyle(Palette.labelSecondary)
                            .padding(.top, Metrics.space8)
                    }
                    ForEach(rows) { row in
                        ChatMessageRow(
                            row: row,
                            senderName: person.displayName,
                            maxBubbleWidth: maxBubbleWidth,
                            reveal: reveal,
                            isLifted: focused?.row.id == row.id,
                            isFlashed: flashedId == row.id,
                            onRetry: { store.retry(row.message, in: match.matchId) },
                            onLongPress: { frame in
                                isComposing = false
                                longPresses += 1
                                focused = FocusedMessage(row: row, frame: frame)
                            },
                            onCopy: { copy(row.message) },
                            onReply: replyAction(for: row.message),
                            onReact: reactAction(for: row.message),
                            onQuoteTap: scrollToOriginal,
                            onReport: reportAction(for: row.message)
                        )
                        .transition(bubbleTransition(fromMe: row.message.fromMe))
                    }
                    if ChatFeatures.typingIndicator && store.isTyping(match.matchId) {
                        TypingIndicator()
                            .padding(.top, Metrics.space8)
                            .transition(.scale(scale: 0.9, anchor: .bottomLeading).combined(with: .opacity))
                    }
                }
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.bottom, Metrics.space8)
            .animation(reduceMotion ? Motion.crossFade : ChatMotion.send, value: messages.filter(\.fromMe).map(\.id))
            .animation(reduceMotion ? Motion.crossFade : ChatMotion.receive, value: messages.filter { !$0.fromMe }.map(\.id))
            .animation(Motion.quick, value: messages)
            .animation(Motion.standard, value: isNewMatch)
        }
        .scrollPosition($scrollPosition)
        .onGeometryChange(for: CGFloat.self) { $0.size.width - Metrics.marginSide * 2 } action: { transcriptWidth = $0 }
        // iMessage: drag left across the transcript to see each message's time.
        .simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in
                    guard !isNewMatch, abs(value.translation.width) > abs(value.translation.height) else { return }
                    reveal = Self.rubberBand(-value.translation.width, limit: ChatMessageRow.timeColumn)
                }
                .onEnded { _ in
                    guard reveal != 0 else { return }
                    withAnimation(reduceMotion ? Motion.crossFade : ChatMotion.swipeRelease) { reveal = 0 }
                }
        )
        .accessibilityAction(named: "Show times") {
            withAnimation(Motion.gesture) { reveal = reveal > 0 ? 0 : ChatMessageRow.timeColumn }
        }
        // A new match reads from the top (intro and starters); a chat stays pinned to the latest.
        .defaultScrollAnchor(isNewMatch ? .top : .bottom)
        // While at the bottom, growing content stays pinned there in the same frame, so a new
        // bubble is on screen as it rises (no catch-up scroll). Scrolled up: nothing moves.
        .defaultScrollAnchor(isNearBottom && !isNewMatch ? .bottom : nil, for: .sizeChanges)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.containerSize.height >= geometry.contentSize.height - 80
        } action: { _, nearBottom in
            isNearBottom = nearBottom
            if nearBottom { hasNewBelow = false }
        }
        .onChange(of: messages.last?.id) { _, _ in
            guard let last = messages.last else { return }
            if isNearBottom {
                // Pinned by the size-change anchor already.
                return
            } else if last.fromMe {
                withAnimation(ChatMotion.send) { scrollPosition.scrollTo(edge: .bottom) }
            } else {
                hasNewBelow = true
            }
        }
        .overlay(alignment: .bottom) {
            if hasNewBelow {
                Button {
                    hasNewBelow = false
                    withAnimation(Motion.standard) { scrollPosition.scrollTo(edge: .bottom) }
                } label: {
                    Label("New message", systemImage: "arrow.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.onAccent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Palette.accent, in: .capsule)
                }
                .buttonStyle(PressScaleButtonStyle())
                .padding(.bottom, Metrics.space8)
                .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
        .animation(Motion.quick, value: hasNewBelow)
        // Tapping the messages closes the keyboard; tapping Send keeps it (iMessage-style), so
        // the app-wide tap-outside rule is suspended here.
        .dismissesKeyboard { isComposing = false }
        .suspendsTapOutsideKeyboardDismiss()
        .softScrollEdges()
        .background(Palette.background)
        .containerBackground(Palette.background, for: .navigation)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                if let replyingTo {
                    ReplyComposerBar(
                        name: replyingTo.fromMe ? String(localized: "yourself") : person.displayName,
                        text: replyingTo.text
                    ) {
                        self.replyingTo = nil
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            ChatComposer(
                text: $draft,
                placeholder: isNewMatch ? String(localized: "Say hello to \(person.displayName)") : String(localized: "Message"),
                focus: $isComposing,
                onSend: send
            )
            }
            .animation(Motion.quick, value: replyingTo)
            .background(Palette.background)
        }
        .navigationBarTitleDisplayMode(.inline)
        // Not `.editor`: that role moves the principal item (avatar + name) to the leading edge.
        .glassBackButton()
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button { onViewProfile(person) } label: {
                    HStack(spacing: Metrics.space8) {
                        ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 14)
                            .frame(width: 28, height: 28)
                        Text(person.displayName)
                            .font(.headline)
                            .foregroundStyle(Palette.labelPrimary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(person.displayName)
                .accessibilityHint("Opens their profile.")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("View profile", systemImage: "person.crop.circle") { onViewProfile(person) }
                    Button("Unmatch", systemImage: "heart.slash", role: .destructive) { isConfirmingUnmatch = true }
                    if ChatFeatures.reporting {
                        Divider()
                        SafetyMenuItems(name: person.displayName, request: $safetyRequest)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Palette.labelPrimary)
                }
                .glassToolbarButton()
                .accessibilityLabel("More")
            }
        }
        .alert("Unmatch \(person.displayName)?", isPresented: $isConfirmingUnmatch) {
            Button("Cancel", role: .cancel) {}
            Button("Unmatch", role: .destructive) {
                Task { if await store.unmatch(match.matchId) { dismiss() } }
            }
        } message: {
            Text("This chat will disappear for both of you, and you can't match again.")
        }
        .safetyActions(for: person, request: $safetyRequest) { dismiss() }
        // Unmatched by the other person (or elsewhere): close the chat.
        .onChange(of: store.removedMatchIds.contains(match.matchId)) { _, removed in
            if removed { dismiss() }
        }
        .overlay {
            if let focused {
                MessageFocusOverlay(
                    message: focused.row.message,
                    hasTail: focused.row.hasTail,
                    frame: focused.frame,
                    maxBubbleWidth: maxBubbleWidth,
                    onReply: replyAction(for: focused.row.message),
                    onCopy: { copy(focused.row.message) },
                    onReport: reportAction(for: focused.row.message),
                    onTapback: reactAction(for: focused.row.message),
                    currentTapback: focused.row.message.reactions.first(where: \.fromMe)?.reaction,
                    onDismiss: { self.focused = nil }
                )
                // It animates itself in and out; insert and remove it without a fade.
                .transition(.identity)
            }
        }
        .overlay(alignment: .top) {
            if isShowingCopied {
                CopiedHUD()
                    .padding(.top, Metrics.space8)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .animation(Motion.quick, value: isShowingCopied)
        .sensoryFeedback(.impact(weight: .medium), trigger: longPresses)
        .sensoryFeedback(.impact(weight: .light), trigger: sentCount)
        .sensoryFeedback(.impact(weight: .light), trigger: reactions)
        .onChange(of: draft) { _, text in
            if ChatFeatures.typingIndicator { store.draftChanged(text, in: match.matchId) }
        }
        .onChange(of: store.isTyping(match.matchId)) { _, typing in
            if typing && isNearBottom {
                withAnimation(Motion.quick) { scrollPosition.scrollTo(edge: .bottom) }
            }
        }
        .sensoryFeedback(.selection, trigger: starterTaps)
        .task {
            await store.open(match.matchId)
            await optionsStore.loadIfNeeded()
            // Matches send a light card; starters need the full profile.
            if match.person.isLight {
                full = try? await optionsStore.fetchPerson(match.person.userId)
            }
        }
        .onDisappear { store.close(match.matchId) }
    }

    /// Follows the finger 1:1 up to the time column, then resists (iOS rubber-banding).
    static func rubberBand(_ distance: CGFloat, limit: CGFloat) -> CGFloat {
        guard distance > 0 else { return 0 }
        guard distance > limit else { return distance }
        let over = distance - limit
        return limit + over / (1 + over / limit) * 0.55
    }

    /// Mine rises out of the composer from the bottom-trailing corner, slightly small, and
    /// settles with a touch of overshoot. No fade: the text stays readable the whole way,
    /// as in Messages. Theirs grows from the bottom-leading corner. Reduce Motion: a fade.
    private func bubbleTransition(fromMe: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        if fromMe {
            return .asymmetric(
                insertion: .scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .offset(y: 44)),
                removal: .opacity
            )
        }
        return .asymmetric(
            insertion: .scale(scale: 0.85, anchor: .bottomLeading).combined(with: .opacity),
            removal: .opacity
        )
    }

    private func copy(_ message: ChatMessage) {
        UIPasteboard.general.string = message.text
        isShowingCopied = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            isShowingCopied = false
        }
    }

    private func send() {
        let text = draft
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        draft = ""
        store.send(text, in: match, replyingTo: replyingTo)
        replyingTo = nil
        sentCount += 1
    }

    /// Reply needs the message on the server (it's quoted by id).
    private func replyAction(for message: ChatMessage) -> (() -> Void)? {
        guard ChatFeatures.replies, message.serverId != nil else { return nil }
        return {
            replyingTo = message
            isComposing = true
        }
    }

    private func reactAction(for message: ChatMessage) -> ((Tapback) -> Void)? {
        guard ChatFeatures.tapbacks, message.serverId != nil else { return nil }
        return { tapback in
            reactions += 1
            Task { await store.react(tapback, to: message, in: match.matchId) }
        }
    }

    /// Report message: theirs only, and only once it's on the server (it's sent by id).
    private func reportAction(for message: ChatMessage) -> (() -> Void)? {
        guard ChatFeatures.reporting, !message.fromMe, message.serverId != nil else { return nil }
        return { safetyRequest = .report(message) }
    }

    /// A reply quote: scroll to the original (if loaded) and flash it.
    private func scrollToOriginal(_ serverId: String) {
        guard let original = messages.first(where: { $0.serverId == serverId }) else { return }
        withAnimation(Motion.standard) { scrollPosition.scrollTo(id: original.id, anchor: .center) }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            flashedId = original.id
            try? await Task.sleep(for: .milliseconds(700))
            flashedId = nil
        }
    }
}
