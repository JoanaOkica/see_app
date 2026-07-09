import XCTest
import ImageIO
import UniformTypeIdentifiers
@testable import CameraAimingCoach

/// Verifies EXIF/GPS is removed on every persist/transmit path (threat model #3).
final class ExifSanitizerTests: XCTestCase {

    /// Build a tiny JPEG that carries a GPS dictionary, so we can prove it's gone
    /// after sanitization.
    private func jpegWithGPS() -> Data? {
        let size = 8
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx?.fill(CGRect(x: 0, y: 0, width: size, height: size))
        guard let image = ctx?.makeImage() else { return nil }

        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let gps: [CFString: Any] = [
            kCGImagePropertyGPSLatitude: 37.7749,
            kCGImagePropertyGPSLongitude: 122.4194
        ]
        CGImageDestinationAddImage(dest, image, [kCGImagePropertyGPSDictionary: gps] as CFDictionary)
        CGImageDestinationFinalize(dest)
        return out as Data
    }

    func testGpsPresentInFixture() throws {
        let data = try XCTUnwrap(jpegWithGPS())
        XCTAssertTrue(ExifSanitizer.containsLocation(data), "fixture should carry GPS")
    }

    func testSanitizerRemovesGps() throws {
        let data = try XCTUnwrap(jpegWithGPS())
        let clean = try XCTUnwrap(ExifSanitizer.stripLocation(from: data))
        XCTAssertFalse(ExifSanitizer.containsLocation(clean), "GPS must be stripped")
    }

    func testSanitizerReturnsNilOnGarbage() {
        // On failure we return nil (never pass the original through).
        XCTAssertNil(ExifSanitizer.stripLocation(from: Data([0x00, 0x01, 0x02])))
    }
}
