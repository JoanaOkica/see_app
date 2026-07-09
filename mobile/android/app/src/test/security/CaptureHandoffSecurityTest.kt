package coach.aiming.camera.security

import coach.aiming.camera.capture.CaptureDisposition
import coach.aiming.camera.capture.CaptureHandoff
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** Mirrors iOS handoff invariants — data-flow §3 enforced as tests. */
class CaptureHandoffSecurityTest {

    @Test fun outboundShareRequiresConsent() {
        val h = CaptureHandoff(CaptureDisposition.SHARE_APP, exifStripped = true,
            capturedAtMs = 0.0, consentConfirmed = false)
        assertNotNull(h.rejectionReason())
    }

    @Test fun outboundShareRequiresExifStripping() {
        val h = CaptureHandoff(CaptureDisposition.SHARE_APP, exifStripped = false,
            capturedAtMs = 0.0, consentConfirmed = true)
        assertNotNull(h.rejectionReason())
    }

    @Test fun cloudRequiresDisclosedVendor() {
        val h = CaptureHandoff(CaptureDisposition.CLOUD_READER, exifStripped = true,
            capturedAtMs = 0.0, consentConfirmed = true, cloudVendor = null)
        assertNotNull(h.rejectionReason())
    }

    @Test fun localSaveRequiresExifStripping() {
        val h = CaptureHandoff(CaptureDisposition.SAVE_LOCAL, exifStripped = false,
            capturedAtMs = 0.0, consentConfirmed = false)
        assertNotNull(h.rejectionReason())
    }

    @Test fun discardNeedsNoConsent() {
        val h = CaptureHandoff(CaptureDisposition.DISCARD, exifStripped = false,
            capturedAtMs = 0.0, consentConfirmed = false)
        assertNull(h.rejectionReason())
    }

    @Test fun validCloudHandoffPasses() {
        val h = CaptureHandoff(CaptureDisposition.CLOUD_READER, exifStripped = true,
            capturedAtMs = 0.0, consentConfirmed = true, cloudVendor = "acme-zdr")
        assertNull(h.rejectionReason())
    }
}
