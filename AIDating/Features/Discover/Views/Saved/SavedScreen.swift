import SwiftUI

/// Saved, pushed from the Discover bookmark.
/// Private list, newest first. Tap a tile for the full profile (zoom); long-press for Like / Pass / Remove.
struct SavedScreen: View {
    let model: SavedModel
    let zoom: Namespace.ID
    let onOpen: (SavedPerson) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var undoTask: Task<Void, Never>?

    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(Palette.background, for: .navigation)
            .navigationTitle("Saved")
            .navigationBarTitleDisplayMode(.large)
            .toolbarRole(.editor)
            .glassBackButton()
            // Its own page: no tab bar.
            .toolbarVisibility(.hidden, for: .tabBar)
            .task { await model.refresh() }
            .safeAreaInset(edge: .bottom) {
                if model.lastRemoved != nil {
                    UndoToast(message: "Removed from Saved. They'll show up in Discover again.") {
                        Task { await model.undoRemove() }
                    }
                    .padding(.bottom, Metrics.space8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.lastRemoved)
            .onChange(of: model.lastRemoved) { _, removed in
                undoTask?.cancel()
                guard removed != nil else { return }
                undoTask = Task {
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { model.dismissUndo() }
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            DelayedProgressView()
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load Saved", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") { Task { await model.refresh() } }
                    .secondaryButtonStyle()
            }
        case .ready:
            if model.saved.isEmpty {
                EmptyStateView(
                    systemImage: "bookmark",
                    title: "Nothing saved yet",
                    message: "Tap the bookmark when you want to come back to someone. Only you can see who you save."
                ) {
                    await model.refresh()
                }
            } else {
                grid
            }
        }
    }

    private var grid: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.space16) {
                Text(model.isFull
                     ? "Only you can see who you save."
                     : "Only you can see who you save. \(model.saved.count) of \(model.limit).")
                    .font(.subheadline)
                    .foregroundStyle(Palette.labelSecondary)
                if model.isFull {
                    fullBanner
                }
                ErrorFooter(message: model.errorMessage)
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(model.saved) { item in
                        Button { onOpen(item) } label: {
                            SavedTile(item: item)
                                .matchedTransitionSource(id: item.id, in: zoom)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                        .contextMenu {
                            Button("Like", systemImage: "heart") {
                                Task { await model.decide(.like, for: item) }
                            }
                            Button("Pass", systemImage: "xmark") {
                                Task { await model.decide(.pass, for: item) }
                            }
                            Button("Remove from saved", systemImage: "bookmark.slash", role: .destructive) {
                                Task { await model.remove(item) }
                            }
                        }
                        // After Like, Pass or Remove the tile scales to 0.9 and fades as the grid reflows.
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
                    }
                }
                .animation(Motion.reduced(Motion.standard, reduceMotion), value: model.saved)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, Metrics.space8)
            .padding(.bottom, Metrics.space24)
        }
        .softScrollEdges()
        .refreshable { await model.refresh() }
    }

    private var fullBanner: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Saved is full · \(model.saved.count) of \(model.limit)")
                .font(.headline)
                .foregroundStyle(Palette.labelPrimary)
            Text("Like or pass on someone here to save more.")
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Metrics.space16)
        .background(Palette.surface, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}
