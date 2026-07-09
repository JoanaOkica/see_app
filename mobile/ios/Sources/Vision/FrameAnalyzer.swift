import Foundation
#if canImport(Vision)
import Vision
import CoreImage
import CoreMedia
#endif

/// Turns a raw camera buffer into `FrameMetrics` entirely on-device.
///
/// The heavy lifting is delegated to the platform Vision framework
/// (`VNDetectRectanglesRequest` for edges/skew/framing) plus lightweight
/// Core Image passes for blur (variance-of-Laplacian) and glare (highlight
/// histogram). No pixels leave this object; only the derived scalars do.
public protocol FrameAnalyzing: AnyObject {
    /// Called for every camera frame on the video output queue.
    /// - Parameters:
    ///   - motion: latest IMU motion magnitude (injected by the capture layer).
    ///   - timestampMs: monotonic frame time.
    /// - Returns: derived metrics; never the image.
    func analyze(pixelBuffer: CVPixelBuffer, motion: Double, timestampMs: Double) -> FrameMetrics
}

#if canImport(Vision)
public final class FrameAnalyzer: FrameAnalyzing {

    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    public init() {}

    public func analyze(pixelBuffer: CVPixelBuffer, motion: Double, timestampMs: Double) -> FrameMetrics {
        guard let rect = detectPrimaryRectangle(pixelBuffer) else {
            return FrameMetrics(timestampMs: timestampMs, targetFound: false, motion: motion)
        }

        let offset = SIMD2<Double>(
            Double((rect.centroid.x - 0.5) * 2),
            // Vision's origin is bottom-left; flip Y so +dy means "target low".
            Double((0.5 - rect.centroid.y) * 2)
        )

        return FrameMetrics(
            timestampMs: timestampMs,
            targetFound: true,
            edgeCoverage: rect.edgeCoverage,
            framingOffset: offset,
            fillRatio: rect.area,
            skewAngle: rect.skewDegrees,
            blurScore: blurScore(pixelBuffer, region: rect.boundingBox),
            glareRatio: glareRatio(pixelBuffer, region: rect.boundingBox),
            motion: motion
        )
    }

    // MARK: - Vision: rectangle detection (edges / skew / framing / distance)

    private struct DetectedRect {
        let centroid: CGPoint     // normalized 0…1, Vision origin (bottom-left)
        let area: Double          // fraction of frame area (fillRatio proxy)
        let skewDegrees: Double   // dominant edge angle vs. horizontal
        let edgeCoverage: Double  // fraction of perimeter inside the frame
        let boundingBox: CGRect
    }

    private func detectPrimaryRectangle(_ buffer: CVPixelBuffer) -> DetectedRect? {
        let request = VNDetectRectanglesRequest()
        request.minimumAspectRatio = 0.3
        request.maximumObservations = 1
        request.minimumConfidence = 0.6
        request.quadratureTolerance = 30

        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up)
        try? handler.perform([request])
        guard let obs = request.results?.first as? VNRectangleObservation else { return nil }

        let bb = obs.boundingBox
        let centroid = CGPoint(x: bb.midX, y: bb.midY)
        // Skew from the top edge slope (topLeft → topRight).
        let dx = obs.topRight.x - obs.topLeft.x
        let dy = obs.topRight.y - obs.topLeft.y
        let skew = Double(atan2(dy, dx)) * 180 / .pi

        return DetectedRect(
            centroid: centroid,
            area: Double(bb.width * bb.height),
            skewDegrees: skew,
            edgeCoverage: edgeCoverage(of: bb),
            boundingBox: bb
        )
    }

    /// How much of the detected rectangle sits inside the [0,1]² frame. A target
    /// running off an edge yields coverage < 1 and triggers a "move" cue.
    private func edgeCoverage(of bb: CGRect) -> Double {
        let clamped = bb.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard bb.width > 0, bb.height > 0 else { return 0 }
        return Double((clamped.width * clamped.height) / (bb.width * bb.height))
    }

    // MARK: - Core Image: blur & glare (implemented against CIFilters in prod)

    /// Variance-of-Laplacian style sharpness → normalized blur [0,1].
    /// Placeholder returns a neutral value; the production implementation runs a
    /// Laplacian convolution over `region` and maps variance to blur.
    private func blurScore(_ buffer: CVPixelBuffer, region: CGRect) -> Double {
        // TODO(vision): CIConvolution3X3 Laplacian + area-average variance.
        return 0.0
    }

    /// Fraction of the target region that is blown-out highlight.
    /// Placeholder; production runs a luminance histogram over `region`.
    private func glareRatio(_ buffer: CVPixelBuffer, region: CGRect) -> Double {
        // TODO(vision): CIAreaHistogram over `region`, count near-max luminance bins.
        return 0.0
    }
}
#endif
