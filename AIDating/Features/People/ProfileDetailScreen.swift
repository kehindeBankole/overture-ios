import SwiftUI

/// Another person's full profile, zoomed out of the Discover photo, Matches avatar or Saved
/// tile it was opened from. Matches and Saved send a light card, so the full profile is
/// fetched (`GET /people/{id}`). Back, edge swipe or drag down closes it.
/// A "…" menu reports or blocks them; either one pops back and hides them everywhere.
struct ProfileDetailScreen: View {
    let person: PersonCard
    /// Discover and Saved: shows Pass/Like. The caller pops first, then plays the fly-off.
    var onDecide: ((SwipeDecision) -> Void)?
    /// Discover only: adds Save for later to the bar.
    var allowsSave = false
    /// Saved only: `bookmark.fill` in the bar, meaning "Remove from saved".
    var onRemoveFromSaved: (() -> Void)?
    /// From Your likes: the bar is one full-width Unlike instead of Pass / Save / Like.
    var onUnlike: (() -> Void)?

    @Environment(ProfileOptionsStore.self) private var optionsStore
    @Environment(\.dismiss) private var dismiss
    @State private var safetyRequest: SafetyRequest?
    @State private var likeCount = 0
    /// The full profile, when `person` was a light card.
    @State private var full: PersonCard?

    private var shown: PersonCard { full ?? person }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.space24) {
                ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 0)
                    .aspectRatio(4 / 5, contentMode: .fit)
                FullProfileView(profile: DisplayProfile(person: shown))
                    .padding(.horizontal, Metrics.marginSide)
                    .animation(Motion.standard, value: full)
            }
            .padding(.bottom, Metrics.space24)
        }
        .scrollIndicators(.hidden)
        .task {
            guard person.isLight else { return }
            full = try? await optionsStore.fetchPerson(person.userId)
        }
        .ignoresSafeArea(.container, edges: .top)
        .heroScrollEdges()
        .background(Palette.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .glassBackButton(context: .photo)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar {
            if ChatFeatures.reporting {
                ToolbarItem(placement: .topBarTrailing) {
                    SafetyMenu(name: person.displayName, request: $safetyRequest)
                }
            }
            if let onRemoveFromSaved {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onRemoveFromSaved) {
                        Image(systemName: "bookmark.fill")
                            .foregroundStyle(Palette.accent)
                    }
                    .glassToolbarButton()
                    .accessibilityLabel("Remove from saved")
                }
            }
        }
        .safetyActions(for: person, request: $safetyRequest) { dismiss() }
        .edgeBar(.bottom) {
            if let onUnlike {
                Button(action: onUnlike) {
                    Label("Unlike", systemImage: "heart.slash")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .borderedButtonStyle()
                .padding(.horizontal, Metrics.marginSide)
                .padding(.top, Metrics.space8)
                .padding(.bottom, Metrics.space16)
            } else if let onDecide {
                DecisionBar(
                    likeCount: likeCount,
                    onPass: { onDecide(.pass) },
                    onSave: allowsSave ? { onDecide(.save) } : nil,
                    onLike: {
                        likeCount += 1
                        onDecide(.like)
                    }
                )
                .padding(.horizontal, Metrics.marginSide)
                .padding(.top, Metrics.space8)
                .padding(.bottom, Metrics.space16)
            }
        }
    }
}
