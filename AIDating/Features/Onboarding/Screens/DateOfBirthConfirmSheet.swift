import SwiftUI

/// "You're 28." counts in with `.numericText`; "Yes, that's right" plays `.success`.
struct DateOfBirthConfirmSheet: View {
    @Binding var isPresented: Bool
    @Environment(OnboardingModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shownAge = BirthDate.minimumAge
    @State private var confirmCount = 0

    var body: some View {
        ConfirmationSheet(
            title: {
                Text("You're \(shownAge).")
                    .contentTransition(.numericText(value: Double(shownAge)))
            },
            message: Text("Born \(model.dateOfBirth.formatted(.dateTime.month(.wide).day().year())). You can't change your date of birth later, so please check it's right."),
            confirmTitle: "Yes, that's right",
            cancelTitle: "Edit date",
            onConfirm: confirm,
            onCancel: { isPresented = false }
        )
        .sensoryFeedback(.success, trigger: confirmCount)
        .task {
            if reduceMotion {
                shownAge = model.age
            } else {
                withAnimation(Motion.standard) { shownAge = model.age }
            }
        }
    }

    private func confirm() {
        confirmCount += 1
        isPresented = false
        model.confirmDateOfBirth()
    }
}
