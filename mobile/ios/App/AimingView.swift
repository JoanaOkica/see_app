import SwiftUI
import CameraAimingCoach

/// The aiming screen. Visually minimal on purpose: the camera preview is a
/// secondary channel; guidance is delivered through `FeedbackPresenter` (speech
/// + haptics). The vision pipeline drives the `GuidanceEngine`, whose cues this
/// view forwards to the presenter.
///
/// This is the composition root that wires the pieces together; the interesting
/// logic lives in the (tested) core, not here.
struct AimingView: View {
    private let engine = GuidanceEngine()
    private let presenter: FeedbackPresenting = FeedbackPresenter()

    var body: some View {
        ZStack {
            CameraPreviewPlaceholder()
                .ignoresSafeArea()
                .accessibilityHidden(true) // the preview conveys nothing to a VoiceOver user
        }
        // The screen as a whole announces the current guidance; individual
        // pixels are not the interface.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Aiming. Follow the spoken guidance."))
        .onDisappear { presenter.stop() }
    }

    /// Consumes a frame from the capture layer, updates the engine, and speaks
    /// any resulting cue. Called on the camera output queue in the real app.
    func onFrame(_ metrics: FrameMetrics) {
        if let cue = engine.update(with: metrics) {
            presenter.present(cue)
        }
    }
}

/// Stand-in for the AVCaptureVideoPreviewLayer host (wired in the full Xcode app).
private struct CameraPreviewPlaceholder: View {
    var body: some View { Color.black }
}
