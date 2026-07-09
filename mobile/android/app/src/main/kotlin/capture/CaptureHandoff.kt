package coach.aiming.camera.capture

/** What the user chose to do with a captured frame. Mirrors iOS `CaptureDisposition`. */
enum class CaptureDisposition { DISCARD, SAVE_LOCAL, SHARE_APP, CLOUD_READER }

/**
 * Immutable description of a handoff decision. Carries NO location by design.
 * The image bytes travel separately and only after passing through [ExifSanitizer].
 * Contract: mobile/shared/contracts/capture-handoff.schema.json
 */
data class CaptureHandoff(
    val disposition: CaptureDisposition,
    val exifStripped: Boolean,
    val capturedAtMs: Double,
    val consentConfirmed: Boolean,
    val cloudVendor: String? = null,
    val qualityConfidence: Double = 0.0,
) {
    /** Returns null if valid, or a reason string to reject. Enforced at the trust boundary. */
    fun rejectionReason(): String? {
        if (disposition == CaptureDisposition.SHARE_APP || disposition == CaptureDisposition.CLOUD_READER) {
            if (!consentConfirmed) return "consent not confirmed for outbound handoff"
            if (!exifStripped) return "image not EXIF-stripped before outbound handoff"
        }
        if (disposition == CaptureDisposition.SAVE_LOCAL && !exifStripped)
            return "image not EXIF-stripped before local save"
        if (disposition == CaptureDisposition.CLOUD_READER && cloudVendor.isNullOrEmpty())
            return "cloud disposition requires a disclosed ZDR vendor"
        return null
    }
}
