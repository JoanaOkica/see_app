package coach.aiming.camera.audio

/** Engine operating states. Mirrors iOS `GuidanceState`. See docs/PRODUCT_SPEC.md §4. */
enum class GuidanceState { SEARCHING, FRAMING, QUALITY, STABILIZING, CAPTURING, HANDOFF, ERROR }

/** Fixed, terse instruction vocabulary (docs/ACCESSIBILITY_GUIDELINES.md §2). */
enum class CueKind {
    POINT_AT_TARGET,
    MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN,
    TILT_UP, TILT_DOWN, ROTATE_LEVEL,
    CLOSER, FARTHER,
    REDUCE_GLARE,
    HOLD_STEADY,
    CAPTURING, CAPTURED,
    ERROR,
}

/** Haptic pattern conveying state independently of audio (usable sound-off). */
enum class HapticPattern { NONE, TICK, RISING, STEADY_PULSE, CONFIRM, ERROR_BUZZ }

/** Optional non-speech audio marking a state transition. */
enum class Earcon { NONE, TARGET_FOUND, STABILIZING, CAPTURE, ERROR }

/**
 * A single guidance instruction. At most one cue is active at a time.
 * Contract: mobile/shared/contracts/guidance-cue.schema.json
 */
data class GuidanceCue(
    val state: GuidanceState,
    val kind: CueKind,
    /** 0 informational .. 3 critical. Higher urgency may interrupt a lower one. */
    val urgency: Int,
    val haptic: HapticPattern = HapticPattern.NONE,
    val earcon: Earcon = Earcon.NONE,
) {
    /** Localization key resolved by the presentation layer — never hardcoded English. */
    val speechKey: String get() = "cue.${kind.name.lowercase()}"
}
