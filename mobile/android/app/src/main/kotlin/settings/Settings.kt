package coach.aiming.camera.settings

import coach.aiming.camera.capture.CaptureDisposition

/**
 * User preferences for the aiming experience. Stored locally only (no account,
 * no sync in v1). All values are non-sensitive. Mirrors iOS `Settings`.
 */
data class Settings(
    /** Master switch for the OPT-IN cloud reader. Off by default (threat model #2). */
    val cloudReaderEnabled: Boolean = false,
    val cloudVendorId: String? = null,
    /** Feedback channels — both on by default; redundant channels. */
    val speechEnabled: Boolean = true,
    val hapticsEnabled: Boolean = true,
    val earconsEnabled: Boolean = true,
    val verbosity: Verbosity = Verbosity.TERSE,
    /** Default post-capture disposition; DISCARD keeps the strongest privacy posture. */
    val defaultDisposition: CaptureDisposition = CaptureDisposition.DISCARD,
) {
    enum class Verbosity { TERSE, VERBOSE }
}

/** Injectable KV persistence (SharedPreferences in production, in-memory in tests). */
interface KeyValueStore {
    fun getString(key: String): String?
    fun putString(key: String, value: String?)
}
