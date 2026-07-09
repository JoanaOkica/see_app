import XCTest
@testable import CameraAimingCoach

/// Enforces the data-flow invariants (docs/DATA_FLOW_DIAGRAM.md §3) as tests, so
/// a regression that would let an unsanitized or unconsented image cross a trust
/// boundary fails CI.
final class CaptureHandoffSecurityTests: XCTestCase {

    func testOutboundShareRequiresConsent() {
        let h = CaptureHandoff(disposition: .shareApp, exifStripped: true,
                               capturedAtMs: 0, consentConfirmed: false)
        XCTAssertNotNil(h.rejectionReason(), "share without consent must be rejected")
    }

    func testOutboundShareRequiresExifStripping() {
        let h = CaptureHandoff(disposition: .shareApp, exifStripped: false,
                               capturedAtMs: 0, consentConfirmed: true)
        XCTAssertNotNil(h.rejectionReason(), "share of un-stripped image must be rejected")
    }

    func testCloudRequiresDisclosedVendor() {
        let h = CaptureHandoff(disposition: .cloudReader, exifStripped: true,
                               capturedAtMs: 0, consentConfirmed: true, cloudVendor: nil)
        XCTAssertNotNil(h.rejectionReason(), "cloud handoff without a disclosed vendor must be rejected")
    }

    func testLocalSaveRequiresExifStripping() {
        let h = CaptureHandoff(disposition: .saveLocal, exifStripped: false,
                               capturedAtMs: 0, consentConfirmed: false)
        XCTAssertNotNil(h.rejectionReason(), "local save of un-stripped image must be rejected")
    }

    func testDiscardNeedsNoConsent() {
        let h = CaptureHandoff(disposition: .discard, exifStripped: false,
                               capturedAtMs: 0, consentConfirmed: false)
        XCTAssertNil(h.rejectionReason(), "discarding an in-memory frame is always allowed")
    }

    func testValidCloudHandoffPasses() {
        let h = CaptureHandoff(disposition: .cloudReader, exifStripped: true,
                               capturedAtMs: 0, consentConfirmed: true, cloudVendor: "acme-zdr")
        XCTAssertNil(h.rejectionReason())
    }

    /// The coordinator must never transmit if sanitization fails — it returns an
    /// error rather than passing the original bytes through.
    func testCoordinatorRejectsWhenSanitizationFails() {
        let photo = StubPhoto(data: Data([0x00, 0x01]))   // not a valid image → strip fails
        let sink = SpySink()
        let coord = FrameCaptureCoordinator(photo: photo, sink: sink)
        let exp = expectation(description: "captured")
        coord.capture { _ in exp.fulfill() }
        wait(for: [exp], timeout: 1)

        let result = coord.resolve(CaptureHandoff(disposition: .shareApp, exifStripped: true,
                                                  capturedAtMs: 0, consentConfirmed: true))
        if case .failure(.sanitizationFailed) = result {
            XCTAssertFalse(sink.performed, "no image should reach the sink when sanitization fails")
        } else {
            XCTFail("expected sanitizationFailed")
        }
    }

    // MARK: Stubs
    private final class StubPhoto: PhotoSource {
        let data: Data
        init(data: Data) { self.data = data }
        func captureStill(completion: @escaping (Result<Data, Error>) -> Void) {
            completion(.success(data))
        }
    }
    private final class SpySink: HandoffSink {
        var performed = false
        func perform(_ handoff: CaptureHandoff, imageData: Data) { performed = true }
    }
}
