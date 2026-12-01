import SwiftUI

/// Settings → Blocked people. Unblock has no confirm: the row fades and Undo is offered for 4 s.
struct BlockedPeopleScreen: View {
    @Environment(SafetyModel.self) private var safety
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var undoTask: Task<Void, Never>?

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background)
            .navigationTitle("Blocked people")
            .navigationBarTitleDisplayMode(.large)
            .toolbarRole(.editor)
            .glassBackButton()
            .task { await safety.loadBlocked() }
            .safeAreaInset(edge: .bottom) {
                if let last = safety.lastUnblocked {
                    UndoToast(message: "Unblocked \(last.item.person.displayName).") {
                        Task { await safety.undoUnblock() }
                    }
                    .padding(.bottom, Metrics.space8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: safety.lastUnblocked)
            .onChange(of: safety.lastUnblocked) { _, last in
                undoTask?.cancel()
                guard last != nil else { return }
                undoTask = Task {
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { safety.dismissUndo() }
                }
            }
            .onDisappear { safety.dismissUndo() }
    }

    @ViewBuilder
    private var content: some View {
        switch safety.blockedPhase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load blocked people", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await safety.loadBlocked() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if safety.blocked.isEmpty {
                ContentUnavailableView {
                    Label {
                        Text("No one blocked").font(.editorialTitle)
                    } icon: {
                        Image(systemName: "nosign")
                    }
                } description: {
                    Text("If you block someone, they'll show up here. You can unblock them anytime.")
                }
                .foregroundStyle(Palette.labelPrimary)
                .transition(.opacity)
            } else {
                list
            }
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space16) {
                Text("They can't see you and you can't see them.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.labelSecondary)
                ErrorFooter(message: safety.errorMessage)
                InsetGroup {
                    ForEach(safety.blocked) { item in
                        BlockedPersonRow(item: item) {
                            Task { await safety.unblock(item) }
                        }
                        .transition(.opacity)
                    }
                }
                Text("Unblocking lets you see each other in Discover again. It doesn't bring back a match or chat.")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .padding(.horizontal, Metrics.marginSide)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: safety.blocked)
        }
        .softScrollEdges()
        .refreshable { await safety.loadBlocked() }
    }
}
