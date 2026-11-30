import SwiftUI

/// Home: a greeting, then what changed:
/// likes, new matches, unread messages, one profile nudge, and two shortcut rows.
struct HomeScreen: View {
    let model: HomeModel
    let notifications: NotificationsModel
    let saved: SavedModel
    let settings: SettingsModel
    let onGoToDiscover: () -> Void
    let onOpenChat: (Match) -> Void
    let onGoToMatches: () -> Void
    let onEditProfile: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var zoom
    @State private var path: [HomeRoute] = []
    /// The nudge's xmark hides it for 7 days.
    @AppStorage("home.nudgeDismissedAt") private var nudgeDismissedAt: Double = 0

    var body: some View {
        NavigationStack(path: $path) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .containerBackground(Palette.background, for: .navigation)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        BellButton(unreadCount: notifications.unreadCount) { path.append(.notifications) }
                    }
                }
                .navigationDestination(for: HomeRoute.self, destination: destination)
                .tabBarAfterDetail(isDetailShown: !path.isEmpty)
        }
        .task {
            await model.refreshIfStale()
            await notifications.refreshBadge()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await model.refreshIfStale()
                    await notifications.refreshBadge()
                }
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: HomeRoute) -> some View {
        switch route {
        case .notifications:
            NotificationsScreen(model: notifications) {
                path.removeAll()
                onGoToDiscover()
            } onMatch: { match in
                path.removeAll()
                onOpenChat(match)
            }
        case .datingMode:
            DatingModeScreen(model: settings)
        case .saved:
            SavedScreen(model: saved, zoom: zoom) { path.append(.savedProfile($0)) }
        case .savedProfile(let item):
            ProfileDetailScreen(
                person: item.person,
                onDecide: { decision in leaveSavedProfile { await saved.decide(decision, for: item) } },
                onRemoveFromSaved: { leaveSavedProfile { await saved.remove(item) } }
            )
            .navigationTransition(.zoom(sourceID: item.id, in: zoom))
        }
    }

    /// Pop back to Saved first, then run the action, so the tile animates out in view.
    private func leaveSavedProfile(_ action: @escaping () async -> Void) {
        path.removeLast()
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 400))
            await action()
            await model.refresh()
        }
    }

    @ViewBuilder
    private var content: some View {
        if let data = model.data {
            list(data)
        } else if model.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't load Home", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.refresh() } }
                    .secondaryButtonStyle()
            }
        } else {
            DelayedProgressView()
        }
    }

    private var greeting: LocalizedStringKey {
        switch HomeModel.greeting() {
        case .morning: "Good morning"
        case .afternoon: "Good afternoon"
        case .evening: "Good evening"
        }
    }

    private var isNudgeHidden: Bool {
        Date.now.timeIntervalSince1970 - nudgeDismissedAt < 7 * 24 * 60 * 60
    }

    private func list(_ data: HomeData) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space24) {
                Text("\(Text(greeting)), \(data.displayName)")
                    .font(.editorialLargeTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .accessibilityAddTraits(.isHeader)

                if data.isNewUser {
                    NewUserCard(onStartExploring: onGoToDiscover)
                } else {
                    if data.likesYouCount > 0 {
                        LikesYouCard(count: data.likesYouCount, onTap: onGoToDiscover)
                    }
                    if !data.newMatches.isEmpty {
                        newMatches(data.newMatches)
                    }
                    if data.unreadConversations.count > 0 {
                        unreadMessages(data.unreadConversations)
                    }
                }

                if let gap = data.profileGaps.first, !isNudgeHidden {
                    ProfileNudgeCard(gap: gap, isNewUser: data.isNewUser, onEdit: onEditProfile) {
                        withAnimation(Motion.reduced(Motion.standard, reduceMotion)) {
                            nudgeDismissedAt = Date.now.timeIntervalSince1970
                        }
                    }
                    .transition(.opacity)
                }

                shortcuts(data)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
        }
        .softScrollEdges()
        .refreshable { await model.refresh() }
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(Palette.labelSecondary)
            .padding(.horizontal, Metrics.space16)
            .accessibilityAddTraits(.isHeader)
    }

    private func newMatches(_ matches: [ConversationsResponse.NewMatch]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("New matches")
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.space16) {
                    ForEach(matches.prefix(10), id: \.matchId) { item in
                        Button {
                            onOpenChat(Match(matchId: item.matchId, source: .discover, matchedAt: item.matchedAt, person: item.person))
                        } label: {
                            HomeMatchAvatar(person: item.person)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                    }
                }
                .padding(.horizontal, Metrics.space8)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private func unreadMessages(_ unread: HomeData.UnreadConversations) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Unread messages")
            VStack(spacing: 0) {
                ForEach(Array(unread.latest.prefix(3).enumerated()), id: \.element.matchId) { index, conversation in
                    Button {
                        onOpenChat(Match(matchId: conversation.matchId, source: .discover, matchedAt: .distantPast, person: conversation.person))
                    } label: {
                        MessageRow(
                            person: conversation.person,
                            lastMessage: ChatMessage(conversation.lastMessage),
                            isUnread: conversation.unreadCount > 0,
                            isYourTurn: false
                        )
                    }
                    .buttonStyle(.plain)
                    if index < min(unread.latest.count, 3) - 1 {
                        Divider().overlay(Palette.separator).padding(.leading, 84)
                    }
                }
                if unread.count > unread.latest.count {
                    Divider().overlay(Palette.separator).padding(.leading, Metrics.space16)
                    HomeShortcutRow(title: "See all \(unread.count)", value: nil, action: onGoToMatches)
                }
            }
            .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
        }
    }

    private func shortcuts(_ data: HomeData) -> some View {
        VStack(spacing: 0) {
            HomeShortcutRow(title: "Dating mode", value: (settings.mode ?? data.mode).map { Text($0.shortTitle) }) {
                path.append(.datingMode)
            }
            Divider().overlay(Palette.separator).padding(.leading, Metrics.space16)
            HomeShortcutRow(title: "Saved", value: data.savedCount > 0 ? Text(data.savedCount, format: .number) : Text("None yet")) {
                path.append(.saved)
            }
        }
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
    }
}
