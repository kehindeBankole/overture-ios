import PhotosUI
import SwiftUI

/// Add Your First Photo. Required: no Skip.
/// Back returns to Interested In; hidden when the screen opens directly at launch (`/me` says "photo").
struct AddPhotoScreen: View {
    @Environment(OnboardingModel.self) private var model
    @State private var isChoosing = false
    @State private var isPickingPhoto = false
    @State private var isTakingPhoto = false
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.space8) {
                OnboardingHeader(
                    title: "Add your first photo",
                    subtitle: "Pick one where your face is clear. You can add up to 6 later."
                )
                .padding(.bottom, Metrics.space24)

                PhotoSlotView(
                    state: model.photoSlot,
                    onChoose: { isChoosing = true },
                    onRetry: { Task { await model.retryPhotoUpload() } }
                )
                .padding(.bottom, Metrics.space8)

                // Errors sit above the privacy line; no shake.
                ErrorFooter(message: model.errorMessage)
                    .multilineTextAlignment(.center)
                Text("We remove location data from your photos.")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, 30) // title at y 146
            .animation(Motion.quick, value: model.errorMessage)
        }
        .onboardingChrome(showsBackButton: model.path.first != .addPhoto)
        .bottomActions {
            PrimaryButton(title: "Continue", isLoading: model.isSaving) {
                Task { await model.submitPhoto() }
            }
            .disabled(!model.canSubmitPhoto)
        }
        .confirmationDialog("Add a photo", isPresented: $isChoosing, titleVisibility: .hidden) {
            Button("Choose from Photos") { isPickingPhoto = true }
            if CameraPicker.isAvailable {
                Button("Take photo") { isTakingPhoto = true }
            }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPickingPhoto, selection: $pickerItem, matching: .images)
        .fullScreenCover(isPresented: $isTakingPhoto) {
            CameraPicker { data in
                isTakingPhoto = false
                if let data { Task { await model.addPhoto(from: data) } }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await model.addPhoto(from: data)
                }
            }
        }
        .sensoryFeedback(.error, trigger: model.errorCount)
        .sensoryFeedback(.impact(weight: .light), trigger: model.photoSlot.isAdded) { _, added in added }
    }
}
