import SwiftUI

/// Discover: one person's photo per page. Swipe right = Like, left = Pass, up = Save for later;
/// the buttons play the same motion, shorter. Tap the photo for the full profile (zoom).
struct DiscoverScreen: View {
    @Bindable var model: DiscoverModel
    let saved: SavedModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("discover.hasSeenSwipeHint") private var hasSeenHint = false
    @Namespace private var zoom

    /// Which way the current drag is locked after 10 pt.
    private enum DragAxis { case horizontal, up, down }

    @State private var path: [DiscoverRoute] = []
    @State private var dragX: CGFloat = 0
    @State private var dragY: CGFloat = 0
    @State private var dragAxis: DragAxis?
    /// The photo that just left, flying off on its own layer.
    @State private var outgoing: OutgoingCard?
    /// False while the next person waits to fade up into place.
    @State private var incomingShown = true
    @State private var isPastThreshold = false
    @State private var thresholdTicks = 0
    @State private var likeCount = 0
    @State private var errorCount = 0
    @State private var showsHintCaption = false
    @State private var deckSize = CGSize(width: 402, height: 528)
    /// Set by any drag so lifting the finger doesn't also open the profile.
    @State private var suppressTap = false
    /// Where the photo and the toolbar bookmark are, for the save flight.
    @State private var photoFrame: CGRect = .zero
    @State private var bookmarkFrame: CGRect = .zero
    /// The bookmark shows `bookmark.fill` in accent for 600 ms after a save lands.
    @State private var bookmarkFilled = false
    @State private var bookmarkBounces = 0
    @State private var isShowingSavedFull = false
    @State private var lookAgainCount = 0
    /// Hidden while the photo is zoomed into the full profile; fades back after the photo lands.
    @State private var isNameHidden = false

    private var threshold: CGFloat { deckSize.width * 0.35 }
    private var saveThreshold: CGFloat { deckSize.height * 0.25 }
    /// 0…1: how far toward the threshold the photo has moved.
    private var progress: Double { min(1, abs(dragX) / threshold) }
    private var saveProgress: Double { min(1, max(0, -dragY) / saveThreshold) }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // System large title: a transparent bar with the soft scroll-edge blur, as
                // on onboarding. Serif via NavigationBarAppearance.
                .navigationTitle("Discover")
                .navigationBarTitleDisplayMode(.large)
                .containerBackground(Palette.background, for: .navigation)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { bookmarkButton }
                }
                .navigationDestination(for: DiscoverRoute.self, destination: destination)
                // The full profile and Saved are their own pages without the tab bar; the root brings it back
                // smoothly when you return.
                .tabBarAfterDetail(isDetailShown: !path.isEmpty)
        }
        .task {
            await model.start()
            await saved.refresh()
        }
        .onAppear {
            model.onSavedFull = { showSavedFull() }
        }
        .sensoryFeedback(.selection, trigger: thresholdTicks)
        .sensoryFeedback(.impact(weight: .light), trigger: likeCount)
        .sensoryFeedback(.impact(weight: .light), trigger: bookmarkBounces)
        .sensoryFeedback(.error, trigger: errorCount)
        .sensoryFeedback(.impact(weight: .light), trigger: lookAgainCount)
        .onChange(of: path.isEmpty) { _, isEmpty in
            guard isEmpty, isNameHidden else { return }
            withAnimation(Motion.quick.delay(reduceMotion ? 0 : 0.35)) { isNameHidden = false }
        }
        .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.cards.isEmpty)
        .alert("Saved is full", isPresented: $isShowingSavedFull) {
            Button("Open Saved") { path.append(.saved) }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Like or pass on someone in Saved to make room.")
        }
    }

    @ViewBuilder
    private func destination(_ route: DiscoverRoute) -> some View {
        switch route {
        case .profile(let person):
            ProfileDetailScreen(person: person, onDecide: { decideFromProfile($0) }, allowsSave: true)
                .navigationTransition(.zoom(sourceID: person.id, in: zoom))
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

    /// Glass bookmark, trailing in the toolbar: opens Saved. Fills in accent and bounces
    /// when a save lands.
    private var bookmarkButton: some View {
        Button { path.append(.saved) } label: {
            Image(systemName: bookmarkFilled ? "bookmark.fill" : "bookmark")
                .foregroundStyle(bookmarkFilled ? Palette.accent : Palette.labelPrimary)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.bounce, value: reduceMotion ? 0 : bookmarkBounces)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { bookmarkFrame = $0 }
        }
        .glassToolbarButton()
        .accessibilityLabel("Saved")
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load Discover", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.load() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if model.cards.isEmpty {
                DiscoverEmptyState(
                    canLookAgain: model.passedCount > 0,
                    isLoading: model.isResettingPasses,
                    errorMessage: model.resetError,
                    onLookAgain: lookAgain,
                    onRefresh: { await model.reload() }
                )
                .transition(.opacity)
            } else {
                deck
            }
        }
    }

    // MARK: Deck

    private var deck: some View {
        // A scroll view so the photo can be pulled down under the title with the system soft
        // scroll-edge blur, as on onboarding. An upward drag is Save, so it doesn't scroll.
        ScrollView {
            photoStack
                // Fill the visible area between the title and Pass/Like.
                .containerRelativeFrame(.vertical) { length, _ in
                    max(0, length - Metrics.space8 - Metrics.space16)
                }
                .padding(.horizontal, Metrics.marginSide)
                .padding(.top, Metrics.space8)
                .padding(.bottom, Metrics.space16)
        }
        .scrollIndicators(.hidden)
        // The photo fits exactly, so allow a pull anyway to show the soft edge under the title.
        .scrollBounceBehavior(.always, axes: .vertical)
        .scrollDisabled(dragAxis == .horizontal || dragAxis == .up)
        // On the scroll view, not the photo button: a gesture on the button blocks the
        // vertical pull. The photo fills the scroll view, so this is still "swipe the photo".
        .simultaneousGesture(swipe)
        .softScrollEdges()
        .edgeBar(.bottom) {
            VStack(spacing: Metrics.space8) {
                DecisionBar(
                    passGlow: dragX < 0 ? progress : 0,
                    saveGlow: saveProgress,
                    likeGlow: dragX > 0 ? progress : 0,
                    likeCount: likeCount,
                    onPass: { commit(.pass, fromButton: true) },
                    onSave: { commit(.save, fromButton: true) },
                    onLike: { commit(.like, fromButton: true) }
                )
                if showsHintCaption {
                    Text("Swipe or tap")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space16)
        }
        .task(id: model.current?.id) { await playHintIfNeeded() }
        // Warm the cache with the next person's first photo so it never appears half-loaded.
        .task(id: model.upNext?.id) {
            if let url = model.upNext?.photoUrl {
                _ = await PhotoCache.shared.image(for: url)
            }
        }
    }

    private var photoStack: some View {
        ZStack {
            // One photo on the page; nothing waits behind it.
            if let person = model.current {
                currentPhoto(person)
                    .opacity(incomingShown ? 1 : 0)
                    .offset(y: incomingShown || reduceMotion ? 0 : 12)
                    .onAppear(perform: playEntrance)
                    // Last, so each person is a new view and onAppear runs for them.
                    .id(person.id)
            }
            if let outgoing {
                OutgoingCardView(
                    outgoing: outgoing,
                    deckWidth: deckSize.width,
                    content: photo(outgoing.person, indicator: outgoing.indicator)
                ) {
                    finishOutgoing(outgoing)
                }
                .id(outgoing.id)
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            photoFrame = frame
            deckSize = frame.size
        }
    }

    /// The only thing on the page that moves: tap opens the profile, drag swipes.
    private func currentPhoto(_ person: PersonCard) -> some View {
        Button {
            guard !suppressTap else { return }
            // The name block fades out over the first 150 ms of the zoom.
            withAnimation(.easeOut(duration: 0.15)) { isNameHidden = true }
            path.append(.profile(person))
        } label: {
            photo(person, indicator: liveIndicator)
                .matchedTransitionSource(id: person.id, in: zoom)
        }
        .buttonStyle(.plain)
        .offset(x: dragX, y: dragY)
        .rotationEffect(.degrees(reduceMotion ? 0 : Self.tilt(for: dragX, width: deckSize.width)), anchor: Self.tiltAnchor)
        .accessibilityLabel([person.displayName, String(person.age), ProfileDetails.present(person.details.area)]
            .compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint("Opens their profile.")
        .accessibilityAction(named: "Like") { commit(.like, fromButton: true) }
        .accessibilityAction(named: "Pass") { commit(.pass, fromButton: true) }
        .accessibilityAction(named: "Save for later") { commit(.save, fromButton: true) }
    }

    private func photo(_ person: PersonCard, indicator: SwipeIndicator?) -> some View {
        ProfilePhoto(url: person.photoUrl, initials: person.initials)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Name on the photo, clipped to its corners; fades out while zooming to the full profile.
            .overlay {
                PhotoNameOverlay(person: person)
                    .opacity(isNameHidden ? 0 : 1)
                    .clipShape(.rect(cornerRadius: Metrics.radiusCell))
            }
            // The glass indicator sits above the name block.
            .overlay {
                if let indicator {
                    SwipeIndicatorView(indicator: indicator)
                }
            }
            .contentShape(.rect(cornerRadius: Metrics.radiusCell))
    }

    /// The glass circle fades in over the first 40 % of the threshold.
    private var liveIndicator: SwipeIndicator? {
        if dragY < 0 {
            return SwipeIndicator(decision: .save, opacity: min(1, -dragY / (saveThreshold * 0.4)))
        }
        guard dragX != 0 else { return nil }
        return SwipeIndicator(decision: dragX > 0 ? .like : .pass, opacity: min(1, abs(dragX) / (threshold * 0.4)))
    }

    /// Up to 6° while dragging, around a point below the photo, like a page being turned.
    static func tilt(for x: CGFloat, width: CGFloat) -> Double {
        max(-6, min(6, x / (width * 0.5) * 6))
    }

    static let tiltAnchor = UnitPoint(x: 0.5, y: 1.6)

    // MARK: Gesture

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                // Any drag past 10 pt means "not a tap", so lifting the finger never opens the profile.
                suppressTap = true
                let dx = value.translation.width, dy = value.translation.height
                if dragAxis == nil {
                    // Direction lock: horizontal when |dx| > 1.5 × |dy|, vertical when |dy| > 1.5 × |dx|.
                    if abs(dx) > 1.5 * abs(dy) {
                        dragAxis = .horizontal
                    } else if abs(dy) > 1.5 * abs(dx) {
                        dragAxis = dy < 0 ? .up : .down
                    } else {
                        return
                    }
                }
                switch dragAxis {
                case .horizontal:
                    dragX = dx
                    updateThreshold(abs(dragX) > threshold)
                case .up:
                    dragY = min(0, dy)
                    updateThreshold(-dragY > saveThreshold)
                case .down, nil:
                    break // the scroll view pulls; nothing to do
                }
            }
            .onEnded { value in
                defer {
                    dragAxis = nil
                    Task {
                        try? await Task.sleep(for: .milliseconds(300))
                        suppressTap = false
                    }
                }
                switch dragAxis {
                case .horizontal:
                    let velocity = value.velocity.width
                    if abs(dragX) > threshold || abs(velocity) > 800 {
                        let rightward = abs(velocity) > 800 ? velocity > 0 : dragX > 0
                        commit(rightward ? .like : .pass, fromButton: false)
                    } else {
                        springBack()
                    }
                case .up:
                    if -dragY > saveThreshold || value.velocity.height < -800 {
                        commit(.save, fromButton: false)
                    } else {
                        springBack()
                    }
                case .down, nil:
                    break
                }
            }
    }

    private func updateThreshold(_ past: Bool) {
        guard past != isPastThreshold else { return }
        isPastThreshold = past
        thresholdTicks += 1
    }

    private func springBack() {
        withAnimation(Motion.gesture) {
            dragX = 0
            dragY = 0
        }
        isPastThreshold = false
    }

    // MARK: Decisions

    /// Like, pass or save the current person. The decision is sent at once; the photo leaves
    /// on its own layer while the next person fades up into place.
    private func commit(_ decision: SwipeDecision, fromButton: Bool) {
        guard let person = model.current else { return }
        if decision == .save, saved.isFull {
            showSavedFull()
            return
        }
        if decision == .like { likeCount += 1 }
        let style: OutgoingCard.Style
        if reduceMotion {
            style = .fade
        } else if decision == .save {
            style = .save(target: saveTarget)
        } else {
            style = fromButton ? .button : .swipe
        }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            outgoing = OutgoingCard(person: person, decision: decision, startX: dragX, startY: dragY, indicator: liveIndicator, style: style)
            incomingShown = false
            model.decide(decision)
            dragX = 0
            dragY = 0
            isPastThreshold = false
            showsHintCaption = false
        }
    }

    /// From the photo's center to the toolbar bookmark's center.
    private var saveTarget: CGSize {
        guard bookmarkFrame != .zero, photoFrame != .zero else { return CGSize(width: 0, height: -deckSize.height) }
        return CGSize(width: bookmarkFrame.midX - photoFrame.midX, height: bookmarkFrame.midY - photoFrame.midY)
    }

    private func finishOutgoing(_ card: OutgoingCard) {
        outgoing = nil
        guard card.decision == .save else { return }
        // The save landed: the bookmark fills in accent, bounces, then goes back to outline.
        bookmarkFilled = true
        bookmarkBounces += 1
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            withAnimation(Motion.quick) { bookmarkFilled = false }
        }
    }

    /// Saved is full: the photo springs back with `.error`, then the alert.
    private func showSavedFull() {
        errorCount += 1
        springBack()
        isShowingSavedFull = true
    }

    /// Like/Pass/Save on the profile page: zoom back to the photo first, then the motion.
    private func decideFromProfile(_ decision: SwipeDecision) {
        path.removeAll()
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 400))
            commit(decision, fromButton: true)
        }
    }

    /// From a Saved profile: pop first, then the tile scales out of the grid.
    private func leaveSavedProfile(_ action: @escaping () async -> Void) {
        path.removeLast()
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 400))
            await action()
        }
    }

    /// The next person fades in from opacity 0 and rises 12 pt (motion.standard), starting
    /// when the outgoing photo is about half gone. Reduce Motion: 150 ms cross-fade.
    private func playEntrance() {
        guard !incomingShown else { return }
        let delay = switch outgoing?.style {
        case .swipe: 0.12
        case .button: 0.09
        case .save: 0.1
        case .fade, nil: 0.0
        }
        withAnimation(Motion.reduced(Motion.standard, reduceMotion).delay(delay)) {
            incomingShown = true
        }
    }

    /// The empty state fades out; the first photo fades in and rises 12 pt with `.impact(.light)`.
    /// Failure shows the footnote with `.error`.
    private func lookAgain() {
        Task {
            incomingShown = false
            if await model.lookAgain() {
                lookAgainCount += 1
            } else {
                incomingShown = true
                errorCount += 1
            }
        }
    }

    // MARK: First-time hint

    /// First Discover visit only: after 1.5 s the photo nudges right 24 pt and back once.
    private func playHintIfNeeded() async {
        guard !hasSeenHint, model.current != nil else { return }
        try? await Task.sleep(for: .seconds(1.5))
        guard !Task.isCancelled, dragX == 0, outgoing == nil else { return }
        hasSeenHint = true
        withAnimation(Motion.quick) { showsHintCaption = true }
        guard !reduceMotion else { return }
        withAnimation(Motion.gesture) { dragX = 24 }
        try? await Task.sleep(for: .milliseconds(350))
        guard outgoing == nil, dragAxis == nil else { return }
        withAnimation(Motion.gesture) { dragX = 0 }
    }
}
