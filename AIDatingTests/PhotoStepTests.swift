import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import AIDating

struct PhotoStepTests {
    /// A small PNG with a GPS block, like a camera-roll photo.
    nonisolated static func samplePNG(width: Int = 3000, height: Int = 2000, withGPS: Bool = true) -> Data {
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: 0.8, green: 0.3, blue: 0.3, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = context.makeImage()!
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
        let properties: [CFString: Any] = withGPS
            ? [kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 6.45, kCGImagePropertyGPSLongitude: 3.39]]
            : [:]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        CGImageDestinationFinalize(destination)
        return data as Data
    }

    private func properties(of data: Data) -> [CFString: Any] {
        let source = CGImageSourceCreateWithData(data as CFData, nil)!
        return CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
    }

    @Test func preparerMakesASmallJPEGWithoutLocation() throws {
        let input = Self.samplePNG()
        #expect(properties(of: input)[kCGImagePropertyGPSDictionary] != nil)
        let output = try PhotoPreparer.prepare(input)
        let source = CGImageSourceCreateWithData(output as CFData, nil)!
        #expect(CGImageSourceGetType(source) as String? == UTType.jpeg.identifier)
        let props = properties(of: output)
        #expect(props[kCGImagePropertyGPSDictionary] == nil)
        #expect(props[kCGImagePropertyPixelWidth] as? Int == 2048)
    }

    @Test func preparerRejectsNonImages() {
        #expect(throws: PhotoPreparer.Failure.unreadable) {
            try PhotoPreparer.prepare(Data("not a photo".utf8))
        }
    }

    @Test func uploadGoesFromUploadingToAdded() async {
        let photos = MockPhotosService()
        let model = OnboardingModel.test(photos: photos)
        #expect(!model.canSubmitPhoto)
        await model.addPhoto(from: Self.samplePNG(width: 400, height: 500))
        #expect(model.photoSlot.isAdded)
        #expect(model.canSubmitPhoto)
        #expect(await photos.uploads.count == 1)
    }

    @Test func notAnImageShowsTheFormatErrorAndEmptiesTheSlot() async {
        let model = OnboardingModel.test()
        await model.addPhoto(from: Data("nope".utf8))
        #expect(model.photoSlot == .empty)
        #expect(model.errorMessage == "Use a JPEG, PNG or WebP photo.")
    }

    @Test func serverRejectionsEmptyTheSlot() async {
        let photos = MockPhotosService()
        await photos.failNext(with: APIError(statusCode: 413, code: .fileTooLarge))
        let model = OnboardingModel.test(photos: photos)
        await model.addPhoto(from: Self.samplePNG(width: 400, height: 500))
        #expect(model.photoSlot == .empty)
        #expect(model.errorMessage == "This photo is too large. Choose one under 15 MB.")
    }

    @Test func networkFailureKeepsThePhotoAndRetrySucceeds() async {
        let photos = MockPhotosService()
        await photos.failNext(with: URLError(.notConnectedToInternet))
        let model = OnboardingModel.test(photos: photos)
        await model.addPhoto(from: Self.samplePNG(width: 400, height: 500))
        guard case .failed = model.photoSlot else {
            Issue.record("Expected .failed, got \(model.photoSlot)")
            return
        }
        #expect(model.errorMessage == "Couldn't upload. Check your connection and try again.")
        #expect(!model.canSubmitPhoto)
        await model.retryPhotoUpload()
        #expect(model.photoSlot.isAdded)
        #expect(model.errorMessage == nil)
    }

    @Test func multipartBodyHasTheFileField() {
        let file = MultipartFile(field: "photo", fileName: "photo.jpg", mimeType: "image/jpeg", data: Data([0xFF, 0xD8]))
        let (body, contentType) = file.encoded(boundary: "B")
        #expect(contentType == "multipart/form-data; boundary=B")
        let text = String(decoding: body, as: UTF8.self)
        #expect(text.hasPrefix("--B\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n"))
        #expect(text.hasSuffix("\r\n--B--\r\n"))
    }

    @Test func meDecodesPhotosAndCard() throws {
        let json = #"{"user":{"id":"u1","email":"a@b.co"},"profile":{"status":"complete","displayName":"Ada","dateOfBirth":"1998-03-12","dateOfBirthLocked":true,"country":"NG","gender":"woman","showGenderOnProfile":true,"interestedIn":["man"],"bio":null},"photos":[{"id":"p1","url":"http://host.local:3000/files?key=a","position":0,"width":1200,"height":1600}],"card":{"userId":"u1","displayName":"Ada","age":28,"gender":"woman","bio":null,"photoUrl":"http://host.local:3000/files?key=a"},"datingSettings":{"mode":null,"agentOptIn":false,"agentConsentAt":null,"agentConsentVersion":null,"sharedTopics":[]},"onboardingStep":"photo"}"#
        let me = try JSONDecoder().decode(MeResponse.self, from: Data(json.utf8))
        #expect(me.onboardingStep == .photo)
        #expect(me.photos.first?.position == 0)
        #expect(me.card?.photoUrl != nil)
    }
}
