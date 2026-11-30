import ImageIO
import SwiftUI

/// Shows a `LocalPhoto` (a prepared JPEG in memory), decoded off the main thread at
/// display size, filling its frame.
struct LocalPhotoImage: View {
    let photo: LocalPhoto
    @State private var image: Image?

    var body: some View {
        // The image is an overlay so scaledToFill can't grow the view past its frame.
        Palette.fillSecondary
            .overlay {
                if let image {
                    image.resizable().scaledToFill()
                }
            }
            .clipped()
            .task(id: photo.id) {
            let data = photo.jpeg
            let decoded = await Task.detached(priority: .userInitiated) {
                Self.thumbnail(of: data, maxPixelSize: 900)
            }.value
            image = decoded.map { Image(decorative: $0, scale: 1) }
        }
    }

    nonisolated private static func thumbnail(of data: Data, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
