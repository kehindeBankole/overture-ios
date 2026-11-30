import PhotosUI
import SwiftUI

/// Edit Profile photos: up to 6, three per row. The first is the main
/// photo (first in Discover). Changes apply at once, not on Done: tap an empty slot to add,
/// hold a photo to reorder (drag) or for Make main / Delete.
struct EditPhotosGrid: View {
    let model: ProfileModel

    @State private var isChoosing = false
    @State private var isPickingPhoto = false
    @State private var isTakingPhoto = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var lastPhotoToDelete: Photo?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    private var filledCount: Int { model.photos.count + (model.pendingPhoto == nil ? 0 : 1) }
    /// Filled slots plus empties up to the end of the row (one more row when full), max 6.
    private var emptyCount: Int {
        let slots = min(ProfileModel.maxPhotos, (filledCount / 3 + 1) * 3)
        return max(0, slots - filledCount)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(model.photos.enumerated()), id: \.element.id) { index, photo in
                filledSlot(photo, index: index)
            }
            if let pending = model.pendingPhoto {
                pendingSlot(pending)
            }
            ForEach(0..<emptyCount, id: \.self) { _ in
                emptySlot
            }
        }
        .animation(Motion.standard, value: model.photos)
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
        .alert(
            "Remove your last photo?",
            isPresented: Binding(get: { lastPhotoToDelete != nil }, set: { if !$0 { lastPhotoToDelete = nil } }),
            presenting: lastPhotoToDelete
        ) { photo in
            Button("Remove", role: .destructive) { Task { await model.deletePhoto(photo) } }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("You won't appear in Discover until you add another photo.")
        }
    }

    // MARK: Slots

    private func filledSlot(_ photo: Photo, index: Int) -> some View {
        ProfilePhoto(url: photo.url, initials: "", cornerRadius: 16)
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay(alignment: .topLeading) {
                if index == 0 {
                    Text("Main")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.labelPrimary)
                        .padding(.horizontal, Metrics.space8)
                        .padding(.vertical, 4)
                        .background(Palette.surface, in: .capsule)
                        .padding(6)
                }
            }
            .contentShape(.contextMenuPreview, .rect(cornerRadius: 16))
            .contextMenu {
                if index != 0 {
                    Button("Make main photo", systemImage: "star") {
                        Task { await model.movePhoto(photo, to: 0) }
                    }
                }
                Button("Delete", systemImage: "trash", role: .destructive) {
                    delete(photo)
                }
            }
            .draggable(photo.id) {
                ProfilePhoto(url: photo.url, initials: "", cornerRadius: 16)
                    .frame(width: 90, height: 120)
            }
            .dropDestination(for: String.self) { ids, _ in
                guard let id = ids.first, let dragged = model.photos.first(where: { $0.id == id }) else { return false }
                Task { await model.movePhoto(dragged, to: index) }
                return true
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(index == 0 ? "Main photo" : "Photo \(index + 1)")
            .accessibilityAction(named: "Make main photo") {
                Task { await model.movePhoto(photo, to: 0) }
            }
            .accessibilityAction(named: "Delete") { delete(photo) }
    }

    private func pendingSlot(_ pending: ProfileModel.PendingPhoto) -> some View {
        LocalPhotoImage(photo: pending.photo)
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay { Color.black.opacity(0.35) }
            .overlay {
                if pending.failed {
                    Button {
                        Task { await model.retryPhotoUpload() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.headline)
                            .foregroundStyle(Palette.labelPrimary)
                            .frame(width: Metrics.minHit, height: Metrics.minHit)
                            .glassOrFill(in: .circle, context: .photo, interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Try again")
                } else {
                    ProgressRing(progress: pending.progress, size: 32)
                        .accessibilityLabel("Uploading")
                        .accessibilityValue(Text(pending.progress, format: .percent.precision(.fractionLength(0))))
                }
            }
            .clipShape(.rect(cornerRadius: 16))
    }

    private var emptySlot: some View {
        Button { isChoosing = true } label: {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Palette.labelTertiary, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay {
                    Image(systemName: "plus")
                        .font(.title2)
                        .foregroundStyle(Palette.accent)
                }
                .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(!model.canAddPhoto)
        .accessibilityLabel("Add photo")
    }

    private func delete(_ photo: Photo) {
        if model.photos.count == 1 {
            lastPhotoToDelete = photo
        } else {
            Task { await model.deletePhoto(photo) }
        }
    }
}
