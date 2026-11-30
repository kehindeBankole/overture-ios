import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns whatever the picker or camera gave us (HEIC, JPEG, PNG…) into an upright JPEG,
/// at most 2048 px on the long side, with no metadata. Re-encoding drops EXIF, including
/// the GPS position, so location never leaves the phone ("We remove location data").
nonisolated enum PhotoPreparer {
    enum Failure: Error, Equatable {
        /// Not an image ImageIO can read.
        case unreadable
    }

    static let maxPixelSize = 2048
    /// The server's limit. A prepared photo is far below it; this guards odd inputs.
    static let maxBytes = 15 * 1024 * 1024

    static func prepare(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else {
            throw Failure.unreadable
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            // Applies the EXIF orientation to the pixels, so the photo stays upright.
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw Failure.unreadable
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw Failure.unreadable
        }
        // No source properties are copied, so no EXIF or GPS goes into the new file.
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw Failure.unreadable }
        return output as Data
    }
}
