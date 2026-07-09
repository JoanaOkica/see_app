package coach.aiming.camera.unit

import coach.aiming.camera.audio.CueKind
import coach.aiming.camera.audio.GuidanceEngine
import coach.aiming.camera.audio.GuidanceState
import coach.aiming.camera.audio.HapticPattern
import coach.aiming.camera.vision.FrameMetrics
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

/**
 * Mirrors iOS GuidanceEngineTests. Pins down when the app says "capturing" — the
 * one moment a blind user cannot independently verify (threat model #6).
 */
class GuidanceEngineTest {

    private fun good(t: Double, motion: Double = 0.02) = FrameMetrics(
        timestampMs = t, targetFound = true, edgeCoverage = 1.0,
        offsetX = 0.0, offsetY = 0.0, fillRatio = 0.6, skewAngle = 0.0,
        blurScore = 0.1, glareRatio = 0.05, motion = motion,
    )

    @Test fun noTargetSearches() {
        val cue = GuidanceEngine().update(FrameMetrics(timestampMs = 0.0, targetFound = false))
        assertEquals(GuidanceState.SEARCHING, cue?.state)
        assertEquals(CueKind.POINT_AT_TARGET, cue?.kind)
    }

    @Test fun tooFarSaysCloser() {
        val cue = GuidanceEngine().update(
            FrameMetrics(timestampMs = 0.0, targetFound = true, edgeCoverage = 1.0,
                fillRatio = 0.1, blurScore = 0.1))
        assertEquals(CueKind.CLOSER, cue?.kind)
    }

    @Test fun offCenterRightSaysMoveRight() {
        val cue = GuidanceEngine().update(
            FrameMetrics(timestampMs = 0.0, targetFound = true, edgeCoverage = 1.0,
                offsetX = 0.5, fillRatio = 0.6, blurScore = 0.1))
        assertEquals(CueKind.MOVE_RIGHT, cue?.kind)
    }

    @Test fun framingBeatsQuality() {
        val cue = GuidanceEngine().update(
            FrameMetrics(timestampMs = 0.0, targetFound = true, edgeCoverage = 1.0,
                offsetX = 0.5, fillRatio = 0.6, blurScore = 0.9))
        assertEquals(GuidanceState.FRAMING, cue?.state)
    }

    @Test fun blurTriggersQuality() {
        val cue = GuidanceEngine().update(
            FrameMetrics(timestampMs = 0.0, targetFound = true, edgeCoverage = 1.0,
                fillRatio = 0.6, blurScore = 0.9))
        assertEquals(GuidanceState.QUALITY, cue?.state)
        assertEquals(CueKind.HOLD_STEADY, cue?.kind)
    }

    @Test fun conservativeCaptureRequiresManyStableFrames() {
        val e = GuidanceEngine()
        val n = e.thresholds.stableFramesToCapture
        for (i in 0 until n - 1) {
            e.update(good(i * 33.0))
            assertNotEquals("captured too early at $i", GuidanceState.CAPTURING, e.state)
        }
        val cue = e.update(good(n * 33.0))
        assertEquals(GuidanceState.CAPTURING, e.state)
        assertEquals(CueKind.CAPTURING, cue?.kind)
        assertEquals(3, cue?.urgency)
    }

    @Test fun motionResetsStability() {
        val e = GuidanceEngine()
        val n = e.thresholds.stableFramesToCapture
        for (i in 0 until n - 1) e.update(good(i * 33.0))
        e.update(good(n * 33.0, motion = 5.0))
        assertNotEquals(GuidanceState.CAPTURING, e.state)
        e.update(good((n + 1) * 33.0))
        assertNotEquals(GuidanceState.CAPTURING, e.state)
    }

    @Test fun hysteresisPreventsCueChatter() {
        val e = GuidanceEngine()
        fun off(dx: Double, t: Double) = FrameMetrics(
            timestampMs = t, targetFound = true, edgeCoverage = 1.0,
            offsetX = dx, fillRatio = 0.6, blurScore = 0.1)
        assertEquals(CueKind.MOVE_RIGHT, e.update(off(0.5, 0.0))?.kind)
        assertNull(e.update(off(-0.5, 100.0)))                 // within hold → no flip
        assertEquals(CueKind.MOVE_LEFT, e.update(off(-0.5, 600.0))?.kind) // after hold → allowed
    }

    @Test fun watchdogSurfacesStallAsAudibleError() {
        val e = GuidanceEngine()
        e.update(FrameMetrics(timestampMs = 0.0, targetFound = false))
        val cue = e.checkWatchdog(2000.0)
        assertEquals(GuidanceState.ERROR, cue?.state)
        assertEquals(HapticPattern.ERROR_BUZZ, cue?.haptic)
    }

    @Test fun markCapturedAnnouncesHandoff() {
        val cue = GuidanceEngine().markCaptured(500.0)
        assertEquals(GuidanceState.HANDOFF, cue?.state)
        assertEquals(CueKind.CAPTURED, cue?.kind)
    }

    @Test fun identicalCueNotReAnnounced() {
        val e = GuidanceEngine()
        assertNotNull(e.update(FrameMetrics(timestampMs = 0.0, targetFound = false)))
        assertNull(e.update(FrameMetrics(timestampMs = 33.0, targetFound = false)))
    }
}
