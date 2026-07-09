package coach.aiming.camera.audio

import coach.aiming.camera.vision.FrameMetrics
import kotlin.math.abs

/**
 * The heart of Camera-Aiming Coach — a **pure** state machine, a faithful port
 * of the iOS `GuidanceEngine`. It consumes [FrameMetrics] and emits at most one
 * [GuidanceCue] per update, with no dependency on the camera, ML Kit, TextToSpeech,
 * or the vibrator. This keeps the "capturing" decision auditable and unit-testable
 * (threat model #6) and keeps pixels out of the decision path.
 *
 * Drive [update] from a single thread (the analyzer executor). No locks held.
 */
class GuidanceEngine(val thresholds: GuidanceThresholds = GuidanceThresholds()) {

    var state: GuidanceState = GuidanceState.SEARCHING
        private set

    private var currentCue: GuidanceCue? = null
    private var lastCueChangeMs: Double = -Double.MAX_VALUE
    private var lastFrameMs: Double? = null
    private var consecutiveStableFrames = 0

    fun reset() {
        state = GuidanceState.SEARCHING
        currentCue = null
        lastCueChangeMs = -Double.MAX_VALUE
        lastFrameMs = null
        consecutiveStableFrames = 0
    }

    /** Feed one frame's metrics. Returns a new cue to present, or null to hold. */
    fun update(m: FrameMetrics): GuidanceCue? {
        lastFrameMs = m.timestampMs
        if (state == GuidanceState.CAPTURING || state == GuidanceState.HANDOFF) return null
        return transition(evaluate(m), m.timestampMs)
    }

    /** Call periodically so a stalled pipeline never leaves the user silent (#13). */
    fun checkWatchdog(nowMs: Double): GuidanceCue? {
        val last = lastFrameMs ?: return null
        if (state == GuidanceState.HANDOFF) return null
        if (nowMs - last > thresholds.pipelineStallMs) {
            return transition(errorCue(), nowMs, force = true)
        }
        return null
    }

    /** Called by the capture layer once the single frame is grabbed. */
    fun markCaptured(atMs: Double): GuidanceCue? =
        transition(
            GuidanceCue(GuidanceState.HANDOFF, CueKind.CAPTURED, 2,
                HapticPattern.CONFIRM, Earcon.CAPTURE),
            atMs, force = true
        )

    // ---- Decision logic ----

    private fun evaluate(m: FrameMetrics): GuidanceCue {
        if (!m.targetFound) {
            consecutiveStableFrames = 0
            return GuidanceCue(GuidanceState.SEARCHING, CueKind.POINT_AT_TARGET, 1)
        }

        if (!isFramed(m)) {
            consecutiveStableFrames = 0
            return framingCue(m)
        }

        if (m.blurScore >= gate(thresholds.maxBlurScore)) {
            consecutiveStableFrames = 0
            return GuidanceCue(GuidanceState.QUALITY, CueKind.HOLD_STEADY, 2, HapticPattern.STEADY_PULSE)
        }
        if (m.glareRatio >= gate(thresholds.maxGlareRatio)) {
            consecutiveStableFrames = 0
            return GuidanceCue(GuidanceState.QUALITY, CueKind.REDUCE_GLARE, 2, HapticPattern.TICK)
        }

        if (m.motion <= thresholds.steadyMotion) consecutiveStableFrames++ else consecutiveStableFrames = 0

        return if (consecutiveStableFrames >= thresholds.stableFramesToCapture) {
            GuidanceCue(GuidanceState.CAPTURING, CueKind.CAPTURING, 3, HapticPattern.CONFIRM, Earcon.CAPTURE)
        } else {
            GuidanceCue(GuidanceState.STABILIZING, CueKind.HOLD_STEADY, 2, HapticPattern.STEADY_PULSE, Earcon.STABILIZING)
        }
    }

    private fun isFramed(m: FrameMetrics): Boolean {
        if (m.edgeCoverage < thresholds.minEdgeCoverage) return false
        val tol = if (state == GuidanceState.STABILIZING || state == GuidanceState.CAPTURING)
            thresholds.centeredTolerance * thresholds.hysteresis else thresholds.centeredTolerance
        val centered = abs(m.offsetX) <= tol && abs(m.offsetY) <= tol
        val distanceOk = m.fillRatio in thresholds.minFillRatio..thresholds.maxFillRatio
        val level = abs(m.skewAngle) <= thresholds.maxSkewDegrees
        return centered && distanceOk && level
    }

    private fun framingCue(m: FrameMetrics): GuidanceCue {
        if (m.fillRatio < thresholds.minFillRatio)
            return GuidanceCue(GuidanceState.FRAMING, CueKind.CLOSER, 2, HapticPattern.RISING)
        if (m.fillRatio > thresholds.maxFillRatio)
            return GuidanceCue(GuidanceState.FRAMING, CueKind.FARTHER, 2, HapticPattern.TICK)

        val tol = thresholds.centeredTolerance
        if (abs(m.offsetX) > tol || abs(m.offsetY) > tol) {
            return if (abs(m.offsetX) >= abs(m.offsetY)) {
                GuidanceCue(GuidanceState.FRAMING, if (m.offsetX > 0) CueKind.MOVE_RIGHT else CueKind.MOVE_LEFT, 2, HapticPattern.TICK)
            } else {
                GuidanceCue(GuidanceState.FRAMING, if (m.offsetY > 0) CueKind.MOVE_DOWN else CueKind.MOVE_UP, 2, HapticPattern.TICK)
            }
        }
        if (abs(m.skewAngle) > thresholds.maxSkewDegrees)
            return GuidanceCue(GuidanceState.FRAMING, CueKind.ROTATE_LEVEL, 2, HapticPattern.TICK)

        return GuidanceCue(GuidanceState.FRAMING, CueKind.CLOSER, 2, HapticPattern.RISING)
    }

    private fun errorCue() =
        GuidanceCue(GuidanceState.ERROR, CueKind.ERROR, 3, HapticPattern.ERROR_BUZZ, Earcon.ERROR)

    private fun gate(base: Double): Double =
        if (state == GuidanceState.STABILIZING || state == GuidanceState.QUALITY) base * thresholds.hysteresis else base

    // ---- Transition + hysteresis ----

    private fun transition(desired: GuidanceCue, atMs: Double, force: Boolean = false): GuidanceCue? {
        state = desired.state
        val active = currentCue ?: return commit(desired, atMs)
        if (active == desired) return null

        val heldLongEnough = (atMs - lastCueChangeMs) >= thresholds.minCueHoldMs
        val moreUrgent = desired.urgency > active.urgency
        return if (force || moreUrgent || heldLongEnough) commit(desired, atMs) else null
    }

    private fun commit(cue: GuidanceCue, atMs: Double): GuidanceCue {
        currentCue = cue
        lastCueChangeMs = atMs
        return cue
    }
}
