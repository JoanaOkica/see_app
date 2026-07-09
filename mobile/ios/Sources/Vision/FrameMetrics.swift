import Foundation

/// Per-frame, non-reversible scalars derived on-device from the camera and IMU.
///
/// These are the ONLY values the `GuidanceEngine` consumes — never the pixels
/// themselves. Keeping the engine's input to derived scalars is what lets us
/// unit-test the "capturing" decision and audit the data-flow invariants in
/// `docs/DATA_FLOW_DIAGRAM.md`.
///
/// Contract: `mobile/shared/contracts/frame-metrics.schema.json`.
public struct FrameMetrics: Equatable {
    /// Monotonic capture time of the source frame, in milliseconds.
    public let timestampMs: Double

    /// Whether a document/object rectangle was detected this frame.
    public let targetFound: Bool

    /// Fraction of the detected target's perimeter inside the frame (0…1).
    public let edgeCoverage: Double

    /// Target-centroid offset from frame center, normalized to [-1, 1] per axis.
    /// `(0, 0)` is perfectly centered. Positive `dx` = target is to the right.
    public let framingOffset: SIMD2<Double>

    /// Fraction of frame area the target occupies (0…1); a proxy for distance.
    public let fillRatio: Double

    /// Dominant target edge angle vs. horizontal, in degrees (-90…90). 0 = square-on.
    public let skewAngle: Double

    /// 0 = sharp, 1 = fully blurred (variance-of-Laplacian / focus signal).
    public let blurScore: Double

    /// Fraction of the target area that is blown-out highlight (0…1).
    public let glareRatio: Double

    /// Device motion magnitude from the IMU; used to detect "held steady".
    public let motion: Double

    public init(
        timestampMs: Double,
        targetFound: Bool,
        edgeCoverage: Double = 0,
        framingOffset: SIMD2<Double> = .zero,
        fillRatio: Double = 0,
        skewAngle: Double = 0,
        blurScore: Double = 1,
        glareRatio: Double = 0,
        motion: Double = 0
    ) {
        self.timestampMs = timestampMs
        self.targetFound = targetFound
        self.edgeCoverage = edgeCoverage
        self.framingOffset = framingOffset
        self.fillRatio = fillRatio
        self.skewAngle = skewAngle
        self.blurScore = blurScore
        self.glareRatio = glareRatio
        self.motion = motion
    }
}
