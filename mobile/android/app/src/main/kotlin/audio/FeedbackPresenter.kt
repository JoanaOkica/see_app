package coach.aiming.camera.audio

/**
 * Presents [GuidanceCue]s through speech, haptics, and earcons on Android.
 *
 * The decision of *what* to say lives in [GuidanceEngine] (pure/testable); this
 * only decides *how* to render it, cooperating with TalkBack rather than fighting
 * it: request transient audio focus, respect the user's TTS rate, and convey
 * state redundantly via the vibrator (docs/ACCESSIBILITY_GUIDELINES.md §2–4).
 *
 * This interface is implemented by an Android-framework-backed class in the app
 * module (TextToSpeech + VibratorManager + AudioManager focus); kept as an
 * interface here so the guidance loop is unit-testable with a fake presenter.
 */
interface FeedbackPresenting {
    /** Render a cue. Safe to call rapidly; implementations coalesce duplicates. */
    fun present(cue: GuidanceCue)
    /** Immediately silence in-flight speech (e.g., app backgrounded). */
    fun stop()
}
