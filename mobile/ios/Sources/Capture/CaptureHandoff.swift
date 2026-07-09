import Foundation

/// What the user chose to do with a captured frame. Mirrors
/// `mobile/shared/contracts/capture-handoff.schema.json`.
public enum CaptureDisposition: String, Equatable {
    case discard      // default — frame released after handoff
    case saveLocal    // write to device storage (EXIF-stripped)
    case shareApp     // system share sheet to another reader app
    case cloudReader  // opt-in ZDR cloud vendor (per-use consent required)
}

/// Immutable description of a handoff decision. Carries **no location** by
/// design. The image bytes travel separately and only after passing through
/// `ExifSanitizer`.
public struct CaptureHandoff: Equatable {
    public let disposition: CaptureDisposition
    public let exifStripped: Bool
    public let capturedAtMs: Double
    public let consentConfirmed: Bool
    public let cloudVendor: String?
    public let qualityConfidence: Double

    public init(disposition: CaptureDisposition, exifStripped: Bool,
                capturedAtMs: Double, consentConfirmed: Bool,
                cloudVendor: String? = nil, qualityConfidence: Double = 0) {
        self.disposition = disposition
        self.exifStripped = exifStripped
        self.capturedAtMs = capturedAtMs
        self.consentConfirmed = consentConfirmed
        self.cloudVendor = cloudVendor
        self.qualityConfidence = qualityConfidence
    }

    /// Validates the handoff against the security invariants before any bytes
    /// move. Returns `nil` (valid) or a reason string (reject). Enforced at the
    /// trust boundary and asserted in `SecurityTests`.
    public func rejectionReason() -> String? {
        if disposition == .shareApp || disposition == .cloudReader {
            guard consentConfirmed else { return "consent not confirmed for outbound handoff" }
            guard exifStripped else { return "image not EXIF-stripped before outbound handoff" }
        }
        if disposition == .saveLocal && !exifStripped {
            return "image not EXIF-stripped before local save"
        }
        if disposition == .cloudReader && (cloudVendor?.isEmpty ?? true) {
            return "cloud disposition requires a disclosed ZDR vendor"
        }
        return nil
    }
}
