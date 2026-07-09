import XCTest
@testable import CameraAimingCoach

/// Tests the pure decision core. These are the most important tests in the repo:
/// they pin down when the app tells a user "capturing", which is the one moment
/// a blind user cannot independently verify (threat model #6).
final class GuidanceEngineTests: XCTestCase {

    private func goodFrame(t: Double, motion: Double = 0.02) -> FrameMetrics {
        FrameMetrics(timestampMs: t, targetFound: true, edgeCoverage: 1.0,
                     framingOffset: SIMD2<Double>(0, 0), fillRatio: 0.6,
                     skewAngle: 0, blurScore: 0.1, glareRatio: 0.05, motion: motion)
    }

    func testNoTargetSearches() {
        let e = GuidanceEngine()
        let cue = e.update(with: FrameMetrics(timestampMs: 0, targetFound: false))
        XCTAssertEqual(cue?.state, .searching)
        XCTAssertEqual(cue?.kind, .pointAtTarget)
    }

    func testTooFarSaysCloser() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: .zero, fillRatio: 0.1, skewAngle: 0,
                             blurScore: 0.1, glareRatio: 0)
        XCTAssertEqual(e.update(with: m)?.kind, .closer)
    }

    func testTooCloseSaysFarther() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: .zero, fillRatio: 0.95, skewAngle: 0,
                             blurScore: 0.1, glareRatio: 0)
        XCTAssertEqual(e.update(with: m)?.kind, .farther)
    }

    func testOffCenterRightSaysMoveRight() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: SIMD2<Double>(0.5, 0), fillRatio: 0.6,
                             skewAngle: 0, blurScore: 0.1, glareRatio: 0)
        XCTAssertEqual(e.update(with: m)?.kind, .moveRight)
    }

    func testSkewSaysRotateLevel() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: .zero, fillRatio: 0.6, skewAngle: 20,
                             blurScore: 0.1, glareRatio: 0)
        XCTAssertEqual(e.update(with: m)?.kind, .rotateLevel)
    }

    func testFramingBeatsQuality() {
        // Blurry AND off-center: framing must win — no point nagging blur on a
        // target that's out of frame.
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: SIMD2<Double>(0.5, 0), fillRatio: 0.6,
                             skewAngle: 0, blurScore: 0.9, glareRatio: 0)
        XCTAssertEqual(e.update(with: m)?.state, .framing)
    }

    func testBlurTriggersQuality() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: .zero, fillRatio: 0.6, skewAngle: 0,
                             blurScore: 0.9, glareRatio: 0)
        let cue = e.update(with: m)
        XCTAssertEqual(cue?.state, .quality)
        XCTAssertEqual(cue?.kind, .holdSteady)
    }

    func testGlareTriggersReduceGlare() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: true, edgeCoverage: 1,
                             framingOffset: .zero, fillRatio: 0.6, skewAngle: 0,
                             blurScore: 0.1, glareRatio: 0.5)
        XCTAssertEqual(e.update(with: m)?.kind, .reduceGlare)
    }

    func testConservativeCaptureRequiresManyStableFrames() {
        let e = GuidanceEngine()
        let n = e.thresholds.stableFramesToCapture
        var lastCue: GuidanceCue?
        // n-1 good frames must NOT trigger capture.
        for i in 0..<(n - 1) {
            lastCue = e.update(with: goodFrame(t: Double(i) * 33)) ?? lastCue
            XCTAssertNotEqual(e.state, .capturing, "captured too early at frame \(i)")
        }
        // The n-th consecutive good, steady frame triggers capture.
        let cue = e.update(with: goodFrame(t: Double(n) * 33))
        XCTAssertEqual(e.state, .capturing)
        XCTAssertEqual(cue?.kind, .capturing)
        XCTAssertEqual(cue?.urgency, 3)
        _ = lastCue
    }

    func testMotionResetsStability() {
        let e = GuidanceEngine()
        let n = e.thresholds.stableFramesToCapture
        for i in 0..<(n - 1) { _ = e.update(with: goodFrame(t: Double(i) * 33)) }
        // A shaky frame resets the counter…
        _ = e.update(with: goodFrame(t: Double(n) * 33, motion: 5.0))
        XCTAssertNotEqual(e.state, .capturing)
        // …so a single subsequent good frame is not enough to capture.
        _ = e.update(with: goodFrame(t: Double(n + 1) * 33))
        XCTAssertNotEqual(e.state, .capturing)
    }

    func testHysteresisPreventsCueChatter() {
        let e = GuidanceEngine()
        func offset(_ dx: Double, t: Double) -> FrameMetrics {
            FrameMetrics(timestampMs: t, targetFound: true, edgeCoverage: 1,
                         framingOffset: SIMD2<Double>(dx, 0), fillRatio: 0.6,
                         skewAngle: 0, blurScore: 0.1, glareRatio: 0)
        }
        XCTAssertEqual(e.update(with: offset(0.5, t: 0))?.kind, .moveRight)
        // Opposite direction 100ms later (within the hold window) must NOT flip
        // the cue — that would be maddening jitter for the user.
        XCTAssertNil(e.update(with: offset(-0.5, t: 100)))
        // After the hold window, a genuine change is allowed through.
        XCTAssertEqual(e.update(with: offset(-0.5, t: 600))?.kind, .moveLeft)
    }

    func testWatchdogSurfacesStallAsAudibleError() {
        let e = GuidanceEngine()
        _ = e.update(with: FrameMetrics(timestampMs: 0, targetFound: false))
        let cue = e.checkWatchdog(nowMs: 2000)
        XCTAssertEqual(cue?.state, .error)
        XCTAssertEqual(cue?.haptic, .errorBuzz)
        XCTAssertEqual(cue?.urgency, 3)
    }

    func testWatchdogQuietWhenFramesFlowing() {
        let e = GuidanceEngine()
        _ = e.update(with: goodFrame(t: 1000))
        XCTAssertNil(e.checkWatchdog(nowMs: 1100))
    }

    func testMarkCapturedAnnouncesHandoff() {
        let e = GuidanceEngine()
        let cue = e.markCaptured(atMs: 500)
        XCTAssertEqual(cue?.state, .handoff)
        XCTAssertEqual(cue?.kind, .captured)
        XCTAssertEqual(cue?.haptic, .confirm)
    }

    func testIdenticalCueIsNotReAnnounced() {
        let e = GuidanceEngine()
        let m = FrameMetrics(timestampMs: 0, targetFound: false)
        XCTAssertNotNil(e.update(with: m))                     // first: announce
        XCTAssertNil(e.update(with: FrameMetrics(timestampMs: 33, targetFound: false))) // hold
    }
}
