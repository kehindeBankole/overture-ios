import SwiftUI

/// Profile nudge: the first gap the server reports. "Edit profile" opens Edit Profile;
/// the xmark hides it for 7 days.
struct ProfileNudgeCard: View {
    let gap: ProfileGap
    let isNewUser: Bool
    let onEdit: () -> Void
    let onDismiss: () -> Void

    private var title: LocalizedStringKey {
        if isNewUser { return "Add more about you" }
        return switch gap {
        case .prompts: "Add prompts so people know you better"
        case .interests: "Pick a few interests"
        case .basics: "Add a few basics"
        }
    }

    private var message: LocalizedStringKey {
        if isNewUser { return "Prompts, interests and basics help people start a conversation." }
        return switch gap {
        case .prompts: "Profiles with prompts get more conversations started."
        case .interests: "Shared interests make it easier to say hello."
        case .basics: "Basics help people see if you're a fit."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Palette.labelPrimary)
                .padding(.trailing, 28)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Palette.labelSecondary)
            Button("Edit profile", action: onEdit)
                .font(.subheadline)
                .foregroundStyle(Palette.accent)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Metrics.space24 - 4)
        .padding(.vertical, Metrics.space16 + 4)
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
        .overlay(alignment: .topTrailing) {
            Button("Hide for now", systemImage: "xmark", action: onDismiss)
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.labelTertiary)
                .frame(width: Metrics.minHit, height: Metrics.minHit)
                .contentShape(.rect)
                .padding(4)
        }
    }
}
