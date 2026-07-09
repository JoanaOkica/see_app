package coach.aiming.camera.audio

/**
 * Tunable thresholds for the guidance state machine. Kept as data (not scattered
 * magic numbers) so they can be tuned from eval data and asserted in tests.
 * Capture gates are deliberately conservative (threat model #6).
 * Mirrors iOS `GuidanceThresholds`.
 */
data class GuidanceThresholds(
    // Framing
    val minEdgeCoverage: Double = 0.92,
    val centeredTolerance: Double = 0.12,
    val minFillRatio: Double = 0.35,
    val maxFillRatio: Double = 0.85,
    val maxSkewDegrees: Double = 7.0,
    // Quality
    val maxBlurScore: Double = 0.35,
    val maxGlareRatio: Double = 0.15,
    // Stability / capture (conservative)
    val steadyMotion: Double = 0.08,
    val stableFramesToCapture: Int = 6,
    // Hysteresis (anti-chatter)
    val minCueHoldMs: Double = 450.0,
    val hysteresis: Double = 1.4,
    // Watchdog (never silent — threat model #13)
    val pipelineStallMs: Double = 1200.0,
)
