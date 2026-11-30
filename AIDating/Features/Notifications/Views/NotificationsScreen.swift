import SwiftUI

/// Notifications, pushed from the Home bell with the tab
/// bar hidden. "New" (unread when it opened) and "Earlier". Opening marks all read and clears
/// the badge; rows keep their unread look until you leave.
struct NotificationsScreen: View {
    let model: NotificationsModel
    let onLikes: () -> Void
    let onMatch: (Match) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(Palette.background, for: .navigation)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.large)
            .toolbarRole(.editor)
            .glassBackButton()
            .toolbarVisibility(.hidden, for: .tabBar)
            .task { await model.open() }
            .onDisappear { model.close() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load notifications", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.open() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if model.isEmpty {
                // Empty state.
                EmptyStateView(
                    systemImage: "bell",
                    title: "No notifications yet",
                    message: "When someone likes you or you get a match, it'll show up here."
                ) {
                    await model.open()
                }
            } else {
                list
            }
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space24) {
                section("New", model.newRows)
                section("Earlier", model.earlierRows)
                if model.hasMore {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .task { await model.loadMore() }
                }
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.notifications)
        }
        .softScrollEdges()
        .refreshable { await model.open() }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ rows: [NotificationRowItem]) -> some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        Button { open(row) } label: {
                            NotificationRow(item: row)
                        }
                        .buttonStyle(.plain)
                        // New items slide into place with a fade and 4 pt slide, no haptic.
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -4)))
                        if index < rows.count - 1 {
                            Divider().overlay(Palette.separator).padding(.leading, 76)
                        }
                    }
                }
                .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
            }
        }
    }

    private func open(_ row: NotificationRowItem) {
        switch row {
        case .likes:
            onLikes()
        case .match(_, let matchId, let person, let createdAt, _):
            onMatch(Match(matchId: matchId, source: .discover, matchedAt: createdAt, person: person))
        }
    }
}
