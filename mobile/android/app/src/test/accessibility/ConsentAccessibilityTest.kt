package coach.aiming.camera.accessibility

import coach.aiming.camera.consent.CameraAuthorization
import coach.aiming.camera.consent.CameraAuthorizing
import coach.aiming.camera.consent.CameraPermissionFlow
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Logic-level accessibility guarantees for the consent flow (threat model #5).
 * The on-device TalkBack UI assertions run as instrumented Espresso/UI Automator
 * tests in androidTest (mirroring iOS AccessibilityTests) and are gated in
 * accessibility-ci.yml; this JVM test pins the non-UI invariants.
 */
class ConsentAccessibilityTest {

    private class FakeAuthorizer(private val grant: CameraAuthorization) : CameraAuthorizing {
        var requestCount = 0
        override var status: CameraAuthorization = CameraAuthorization.NOT_DETERMINED
        override fun requestAccess(callback: (CameraAuthorization) -> Unit) {
            requestCount++; status = grant; callback(grant)
        }
    }

    @Test fun accessNotRequestedUntilAffirmativeAction() {
        val auth = FakeAuthorizer(CameraAuthorization.AUTHORIZED)
        CameraPermissionFlow(auth) // constructing must not prompt
        assertEquals(0, auth.requestCount)
    }

    @Test fun grantedAnnouncesConfirmation() {
        val auth = FakeAuthorizer(CameraAuthorization.AUTHORIZED)
        val flow = CameraPermissionFlow(auth)
        var announced: String? = null
        flow.userDidAffirmativelyRequestAccess { _, key -> announced = key }
        assertEquals(flow.model.resultAnnouncementKey, announced)
        assertEquals(1, auth.requestCount)
    }

    @Test fun deniedProvidesAudibleRecoveryGuidance() {
        val auth = FakeAuthorizer(CameraAuthorization.DENIED)
        val flow = CameraPermissionFlow(auth)
        var announced: String? = null
        flow.userDidAffirmativelyRequestAccess { _, key -> announced = key }
        assertEquals("consent.camera.deniedRecovery", announced)
    }
}
