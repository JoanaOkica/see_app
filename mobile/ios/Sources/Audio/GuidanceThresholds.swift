import Foundation

/// Tunable thresholds for the guidance state machine.
///
/// These are deliberately *data*, not magic numbers scattered through the
/// engine, so they can be tuned from field/eval data (`ml/eval/`) and asserted
/// in tests. Capture-related gates are intentionally conservative: a false
/// "good frame" is worse than asking the user to try again (threat model #6).
public struct GuidanceThresholds: Equatable {
    // MARK: Framing
    /// Below this edge coverage we consider the target not adequately in-frame.
    public var minEdgeCoverage: Double = 0.92
    /// Normalized centroid offset considered "centered enough" (dead-zone).
    public var centeredTolerance: Double = 0.12
    /// fillRatio window that means "good distance". Below → farther text is too
    /// small to OCR; above → the target is cropped.
    public var minFillRatio: Double = 0.35
    public var maxFillRatio: Double = 0.85
    /// |skewAngle| beyond this (degrees) triggers a "rotate level / tilt" cue.
    public var maxSkewDegrees: Double = 7.0

    // MARK: Quality
    /// blurScore at/above this is too blurry to capture.
    public var maxBlurScore: Double = 0.35
    /// glareRatio at/above this washes out too much of the target.
    public var maxGlareRatio: Double = 0.15

    // MARK: Stability / capture (conservative)
    /// Device motion at/below this counts as "held steady".
    public var steadyMotion: Double = 0.08
    /// Number of consecutive fully-passing frames required before CAPTURING.
    public var stableFramesToCapture: Int = 6

    // MARK: Hysteresis (anti-chatter)
    /// Minimum time a directional cue stays before a same-urgency cue may replace
    /// it, in milliseconds. Prevents left/right flip-flop from sensor jitter.
    public var minCueHoldMs: Double = 450
    /// Relaxation factor applied to thresholds once a gate has been satisfied, so
    /// a metric hovering at the boundary doesn't oscillate in/out. e.g. once
    /// centered, allow drift up to `centeredTolerance * hysteresis` before nagging.
    public var hysteresis: Double = 1.4

    // MARK: Watchdog (never silent — threat model #13)
    /// If no frame arrives within this window, transition to ERROR with audio.
    public var pipelineStallMs: Double = 1200

    public init() {}
}
