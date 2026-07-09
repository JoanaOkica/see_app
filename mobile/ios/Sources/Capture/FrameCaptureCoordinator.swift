import Foundation

/// Orchestrates the single high-quality capture and its disposition, enforcing
/// the data-flow invariants (`docs/DATA_FLOW_DIAGRAM.md` §3) at the trust
/// boundary. Platform capture (AVCapturePhotoOutput) and share (UIActivity) are
/// injected so this coordinator is testable without a camera.
public protocol PhotoSource: AnyObject {
    /// Grab one full-resolution frame as encoded image data. Called only after
    /// the engine reaches `.capturing`.
    func captureStill(completion: @escaping (Result<Data, Error>) -> Void)
}

public protocol HandoffSink: AnyObject {
    /// Perform the platform side of the chosen disposition with sanitized data.
    func perform(_ handoff: CaptureHandoff, imageData: Data)
}

public enum CaptureError: Error, Equatable {
    case sanitizationFailed
    case rejected(String)
}

public final class FrameCaptureCoordinator {

    private let photo: PhotoSource
    private let sink: HandoffSink

    /// In-memory only. Never written to disk here. Cleared after handoff unless
    /// the disposition is `saveLocal`.
    private var pendingImage: Data?

    public init(photo: PhotoSource, sink: HandoffSink) {
        self.photo = photo
        self.sink = sink
    }

    /// Capture the frame and hold it in memory pending the user's disposition
    /// choice, which is presented through an accessible prompt.
    public func capture(completion: @escaping (Result<Void, Error>) -> Void) {
        photo.captureStill { [weak self] result in
            switch result {
            case .success(let data):
                self?.pendingImage = data
                completion(.success(()))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    /// Apply the user's chosen disposition. Sanitizes before any persist/transmit
    /// and validates the handoff invariants. Returns an error rather than ever
    /// letting an unsanitized or unconsented image cross the boundary.
    public func resolve(_ handoff: CaptureHandoff) -> Result<Void, CaptureError> {
        defer {
            if handoff.disposition != .saveLocal { pendingImage = nil }
        }
        guard var data = pendingImage else {
            return .failure(.rejected("no captured frame to resolve"))
        }

        // Discard: nothing leaves memory; just drop it.
        if handoff.disposition == .discard {
            pendingImage = nil
            return .success(())
        }

        // Every other path persists or transmits → sanitize first (invariant #2).
        guard let clean = ExifSanitizer.stripLocation(from: data) else {
            return .failure(.sanitizationFailed)
        }
        data = clean

        // Rebuild the handoff record asserting exifStripped == true, then validate.
        let checked = CaptureHandoff(
            disposition: handoff.disposition,
            exifStripped: true,
            capturedAtMs: handoff.capturedAtMs,
            consentConfirmed: handoff.consentConfirmed,
            cloudVendor: handoff.cloudVendor,
            qualityConfidence: handoff.qualityConfidence
        )
        if let reason = checked.rejectionReason() {
            return .failure(.rejected(reason))
        }

        sink.perform(checked, imageData: data)
        return .success(())
    }
}
