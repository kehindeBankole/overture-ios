import SwiftUI

/// Your likes, pushed from Matches as its own page (no
/// tab bar). The newest like as a featured card, then "Earlier this week" and "Earlier" grids.
/// Tap → profile (zoom from the card); long-press → Unlike. No confirm: an Undo toast for 4 s.
struct LikesScreen: View {
    let model: LikesModel
    let zoom: Namespace.ID
    let onOpen: (LikedPerson) -> Void
    /// "Open chat" from the already-matched alert.
    let onOpenChat: (PersonCard) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var undoTask: Task<Void, Never>?

    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]

    private var featured: LikedPerson? { model.likes.first }
    private var rest: ArraySlice<LikedPerson> { model.likes.dropFirst() }
    private var thisWeek: [LikedPerson] {
        let cutoff = Date.now.addingTimeInterval(-7 * 86_400)
        return rest.filter { $0.likedAt >= cutoff }
    }
    private var earlier: [LikedPerson] {
        let cutoff = Date.now.addingTimeInterval(-7 * 86_400)
        return rest.filter { $0.likedAt < cutoff }
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(Palette.background, for: .navigation)
            .navigationTitle("Your likes")
            .navigationBarTitleDisplayMode(.large)
            .toolbarRole(.editor)
            .glassBackButton()
            .toolbarVisibility(.hidden, for: .tabBar)
            .task { await model.refresh() }
            .safeAreaInset(edge: .bottom) {
                if let unliked = model.lastUnliked {
                    UndoToast(message: "Unliked \(unliked.person.displayName). They won't show up in Discover for a while.") {
                        Task { await model.undoUnlike() }
                    }
                    .padding(.bottom, Metrics.space8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.lastUnliked)
            .onChange(of: model.lastUnliked) { _, unliked in
                undoTask?.cancel()
                guard unliked != nil else { return }
                undoTask = Task {
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { model.dismissUndo() }
                }
            }
            .alert(
                "You've already matched with \(model.alreadyMatched?.displayName ?? "")",
                isPresented: Binding(get: { model.alreadyMatched != nil }, set: { if !$0 { model.alreadyMatched = nil } }),
                presenting: model.alreadyMatched
            ) { person in
                Button("Open chat") { onOpenChat(person) }
                Button("OK", role: .cancel) {}
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load your likes", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.refresh() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if model.likes.isEmpty {
                // Empty state.
                EmptyStateView(
                    systemImage: "heart",
                    title: "No likes waiting",
                    message: "People you like show up here until they like you back. Then they move to Matches."
                ) {
                    await model.refresh()
                }
            } else {
                list
            }
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space24) {
                header
                ErrorFooter(message: model.errorMessage)
                if let featured {
                    card(featured, isFeatured: true)
                        .frame(height: 440)
                }
                section("Earlier this week", thisWeek)
                section("Earlier", earlier)
                if model.hasMore {
                    // Pagination appends to the "Earlier" grid.
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .task { await model.loadMore() }
                }
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.likes)
        }
        .softScrollEdges()
        .refreshable { await model.refresh() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            Text("^[\(model.total) people](inflect: true) you're waiting to hear from")
                .font(.subheadline)
                .foregroundStyle(Palette.labelSecondary)
            Label("Only you can see this", systemImage: "lock.fill")
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Palette.fillSecondary, in: .capsule)
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ items: [LikedPerson]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(items) { item in
                        card(item, isFeatured: false)
                            .aspectRatio(177.0 / 236.0, contentMode: .fit)
                    }
                }
            }
        }
    }

    private func card(_ item: LikedPerson, isFeatured: Bool) -> some View {
        Button { onOpen(item) } label: {
            LikeCard(item: item, isFeatured: isFeatured)
                .matchedTransitionSource(id: item.id, in: zoom)
        }
        .buttonStyle(PressScaleButtonStyle())
        .contextMenu {
            Button("Unlike", systemImage: "heart.slash") {
                Task { await model.unlike(item) }
            }
        }
        .accessibilityHint("Opens their profile.")
        .accessibilityAction(named: "Unlike") { Task { await model.unlike(item) } }
        // After Unlike the card scales to 0.9 and fades as the grid reflows.
        .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
    }
}
