import SwiftUI

/// Date of birth, with its confirm sheet.
struct DateOfBirthScreen: View {
    @Environment(OnboardingModel.self) private var model
    @State private var isConfirming = false

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(spacing: Metrics.space8) {
                OnboardingHeader(
                    title: "When's your birthday?",
                    subtitle: "We show your age, never your birth date."
                )
                .padding(.bottom, Metrics.space24)

                DatePicker(
                    "Date of birth",
                    selection: $model.dateOfBirth,
                    in: ...model.latestAllowedBirthDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.wheel)
                .labelsHidden()

                Text("You're \(model.age)")
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                    .contentTransition(.numericText(value: Double(model.age)))
                    .animation(Motion.quick, value: model.age)
                    .padding(.top, Metrics.space8)

                Text("You must be 18 or older to use the app.")
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
                .multilineTextAlignment(.center)

                ErrorFooter(message: model.errorMessage)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, 30) // title at y 146
            .animation(Motion.quick, value: model.errorMessage)
        }
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: "Continue") { isConfirming = true }
        }
        .sheet(isPresented: $isConfirming) {
            DateOfBirthConfirmSheet(isPresented: $isConfirming)
                .presentationDetents([.medium])
                .sheetStyle()
        }
    }
}
