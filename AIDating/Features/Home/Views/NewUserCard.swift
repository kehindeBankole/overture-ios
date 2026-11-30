import SwiftUI

/// For a new user with nothing yet. Points at Discover.
struct NewUserCard: View {
    let onStartExploring: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            Text("Your matches will show up here")
                .font(.editorialTitle)
                .foregroundStyle(Palette.labelPrimary)
            Text("When you and someone both like each other, you can start a chat. Start by exploring who's around.")
                .font(.body)
                .foregroundStyle(Palette.labelSecondary)
            PrimaryButton(title: "Start exploring", action: onStartExploring)
                .padding(.top, Metrics.space16)
        }
        .padding(Metrics.space24)
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
    }
}
