package coach.aiming.camera.vision

/**
 * Per-frame, non-reversible scalars derived on-device from the camera (ML Kit /
 * TFLite) and the IMU (SensorManager). These are the ONLY values the
 * [coach.aiming.camera.audio.GuidanceEngine] consumes — never the pixels.
 *
 * Contract: mobile/shared/contracts/frame-metrics.schema.json
 * Mirrors the iOS `FrameMetrics` struct.
 */
data class FrameMetrics(
    /** Monotonic capture time of the source frame, milliseconds. */
    val timestampMs: Double,
    /** Whether a document/object rectangle was detected this frame. */
    val targetFound: Boolean,
    /** Fraction of the target perimeter inside the frame (0..1). */
    val edgeCoverage: Double = 0.0,
    /** Target-centroid offset from frame center, normalized [-1,1] per axis. */
    val offsetX: Double = 0.0,
    val offsetY: Double = 0.0,
    /** Fraction of frame area the target occupies (0..1); distance proxy. */
    val fillRatio: Double = 0.0,
    /** Dominant edge angle vs. horizontal, degrees (-90..90). 0 = square-on. */
    val skewAngle: Double = 0.0,
    /** 0 = sharp, 1 = fully blurred. */
    val blurScore: Double = 1.0,
    /** Fraction of the target area that is blown-out highlight (0..1). */
    val glareRatio: Double = 0.0,
    /** Device motion magnitude from the IMU; used to detect "held steady". */
    val motion: Double = 0.0,
)
