package coach.aiming.camera.consent

/**
 * Accessible camera-permission flow. The critical rule (threat model #5): a
 * TalkBack "swipe past / tap through" must never count as informed consent. The
 * affirmative action is an explicit, clearly-labeled control, and the result is
 * announced audibly. Pure logic so it can be unit- and accessibility-tested
 * without a device. Mirrors iOS `CameraPermissionFlow`.
 */
enum class CameraAuthorization { NOT_DETERMINED, AUTHORIZED, DENIED, RESTRICTED }

interface CameraAuthorizing {
    val status: CameraAuthorization
    fun requestAccess(callback: (CameraAuthorization) -> Unit)
}

data class ConsentScreenModel(
    val purposeKey: String,
    val dataHandlingKey: String,
    val affirmativeLabelKey: String,
    val declineLabelKey: String,
    val resultAnnouncementKey: String,
) {
    companion object {
        val cameraPermission = ConsentScreenModel(
            purposeKey = "consent.camera.purpose",
            dataHandlingKey = "consent.camera.dataHandling",
            affirmativeLabelKey = "consent.camera.allow",
            declineLabelKey = "consent.camera.decline",
            resultAnnouncementKey = "consent.camera.granted",
        )
    }
}

class CameraPermissionFlow(
    private val authorizer: CameraAuthorizing,
    val model: ConsentScreenModel = ConsentScreenModel.cameraPermission,
) {
    /**
     * The system prompt is requested ONLY after the user activates the explicit
     * affirmative control — never automatically. [onResult] receives the status
     * plus the localization key to announce audibly.
     */
    fun userDidAffirmativelyRequestAccess(onResult: (CameraAuthorization, String) -> Unit) {
        authorizer.requestAccess { status ->
            val key = when (status) {
                CameraAuthorization.AUTHORIZED -> model.resultAnnouncementKey
                CameraAuthorization.DENIED, CameraAuthorization.RESTRICTED -> "consent.camera.deniedRecovery"
                CameraAuthorization.NOT_DETERMINED -> "consent.camera.tryAgain"
            }
            onResult(status, key)
        }
    }
}
