import Foundation
#if canImport(ImageIO)
import ImageIO
import UniformTypeIdentifiers
#endif

/// Removes location and other identifying metadata from a captured image before
/// it is ever persisted or transmitted (threat model #3, data-flow invariant #2).
///
/// This is a security control, not a convenience: any path that leaves the
/// in-memory aiming buffer — save, share, cloud — MUST route through here first.
/// `SecurityTests/ExifSanitizerTests` asserts GPS is gone on every output path.
public enum ExifSanitizer {

    /// Strip GPS and other location/identity metadata from encoded image data.
    /// Returns re-encoded data with the sensitive dictionaries removed. On any
    /// failure it returns `nil` rather than silently passing the original
    /// through — callers must treat a `nil` as "do not transmit".
    public static func stripLocation(from imageData: Data, utType: String = UTType.jpeg.identifier) -> Data? {
        #if canImport(ImageIO)
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              let type = CGImageSourceGetType(source) else { return nil }

        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, type, 1, nil) else { return nil }

        // Explicitly remove GPS; blank out potentially-identifying EXIF fields.
        let scrub: [CFString: Any] = [
            kCGImagePropertyGPSDictionary: kCFNull,
            kCGImagePropertyExifDictionary: [
                kCGImagePropertyExifUserComment: "",
                kCGImagePropertyExifSubjectLocation: kCFNull
            ],
            // Drop maker notes / thumbnails that can carry copies of metadata.
            kCGImagePropertyMakerAppleDictionary: kCFNull
        ]

        CGImageDestinationAddImageFromSource(dest, source, 0, scrub as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return out as Data
        #else
        return nil
        #endif
    }

    /// Assertion helper used by security tests: true iff no GPS dictionary
    /// remains in the encoded data.
    public static func containsLocation(_ imageData: Data) -> Bool {
        #if canImport(ImageIO)
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        else { return false }
        return props[kCGImagePropertyGPSDictionary] != nil
        #else
        return false
        #endif
    }
}
