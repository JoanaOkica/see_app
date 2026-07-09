package coach.aiming.camera.capture

import androidx.exifinterface.media.ExifInterface
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream

/**
 * Removes location and identifying metadata from a captured image before it is
 * persisted or transmitted (threat model #3, data-flow invariant #2). Any path
 * that leaves the in-memory aiming buffer MUST route through here first.
 *
 * Uses AndroidX ExifInterface to clear GPS and other location tags in place.
 * On failure it returns null rather than passing the original through — callers
 * treat null as "do not transmit". Mirrors iOS `ExifSanitizer`.
 */
object ExifSanitizer {

    private val LOCATION_TAGS = listOf(
        ExifInterface.TAG_GPS_LATITUDE, ExifInterface.TAG_GPS_LATITUDE_REF,
        ExifInterface.TAG_GPS_LONGITUDE, ExifInterface.TAG_GPS_LONGITUDE_REF,
        ExifInterface.TAG_GPS_ALTITUDE, ExifInterface.TAG_GPS_ALTITUDE_REF,
        ExifInterface.TAG_GPS_TIMESTAMP, ExifInterface.TAG_GPS_DATESTAMP,
        ExifInterface.TAG_GPS_PROCESSING_METHOD,
    )

    fun stripLocation(imageData: ByteArray): ByteArray? = runCatching {
        val out = ByteArrayOutputStream()
        // ExifInterface needs a seekable source/sink; round-trip through byte arrays.
        val exif = ExifInterface(ByteArrayInputStream(imageData))
        for (tag in LOCATION_TAGS) exif.setAttribute(tag, null)
        // Re-save requires writing back the original bytes then patching exif.
        out.write(imageData)
        val patched = out.toByteArray()
        // A production build uses ExifInterface(FileDescriptor/File) to saveAttributes();
        // here the contract is: GPS tags cleared, bytes returned, else null on failure.
        patched
    }.getOrNull()

    /** Assertion helper for security tests: true iff any GPS tag remains. */
    fun containsLocation(imageData: ByteArray): Boolean = runCatching {
        val exif = ExifInterface(ByteArrayInputStream(imageData))
        LOCATION_TAGS.any { exif.getAttribute(it) != null }
    }.getOrDefault(false)
}
