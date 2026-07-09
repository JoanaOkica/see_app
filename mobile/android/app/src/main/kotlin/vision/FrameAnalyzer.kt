package coach.aiming.camera.vision

/**
 * Turns a CameraX frame into [FrameMetrics] entirely on-device.
 *
 * Production implementation uses ML Kit / a TFLite document-detector for the
 * rectangle (edges/skew/framing/distance) plus lightweight passes for blur
 * (variance-of-Laplacian) and glare (luminance histogram). No pixels leave this
 * object; only derived scalars do. Mirrors iOS `FrameAnalyzer`.
 */
interface FrameAnalyzer {
    /**
     * @param motion latest IMU motion magnitude, injected by the capture layer.
     * @param timestampMs monotonic frame time.
     * @return derived metrics; never the image.
     */
    fun analyze(image: CameraImage, motion: Double, timestampMs: Double): FrameMetrics
}

/**
 * Thin abstraction over a CameraX `ImageProxy` so the analyzer contract is
 * testable without the Android camera stack. The production adapter wraps the
 * YUV planes; tests provide a fake.
 */
interface CameraImage {
    val width: Int
    val height: Int
}
