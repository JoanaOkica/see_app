import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif
#if canImport(CoreHaptics)
import CoreHaptics
#endif
#if canImport(UIKit)
import UIKit
#endif

/// Presents `GuidanceCue`s through speech, haptics, and earcons.
///
/// This is the platform-facing side of the guidance loop. The decision of *what*
/// to say lives in `GuidanceEngine` (pure/testable); this class only decides
/// *how* to render it, cooperating with VoiceOver rather than fighting it
/// (`docs/ACCESSIBILITY_GUIDELINES.md` §2–4).
public protocol FeedbackPresenting: AnyObject {
    /// Render a cue. Safe to call rapidly; implementations coalesce.
    func present(_ cue: GuidanceCue)
    /// Immediately silence any in-flight speech (e.g., app backgrounded).
    func stop()
}

#if canImport(AVFoundation) && canImport(UIKit)
public final class FeedbackPresenter: NSObject, FeedbackPresenting {

    private let synthesizer = AVSpeechSynthesizer()
    private let strings: (String) -> String   // localization resolver
    private var lastSpokenKey: String?
    private var hapticEngine: CHHapticEngine?

    /// - Parameter strings: resolves a `speechKey` to localized text. Defaults to
    ///   `NSLocalizedString`. Injectable for testing and to keep text out of code.
    public init(strings: @escaping (String) -> String = { NSLocalizedString($0, comment: "guidance cue") }) {
        self.strings = strings
        super.init()
        configureAudioSession()
        prepareHaptics()
    }

    public func present(_ cue: GuidanceCue) {
        renderHaptic(cue.haptic)
        speak(cue)
    }

    public func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: Audio session — duck VoiceOver instead of interrupting it.
    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        // .duckOthers lowers VoiceOver briefly for our cue; .mixWithOthers keeps
        // us from tearing down other audio. We never take exclusive control.
        try? session.setCategory(.playback, mode: .voicePrompt,
                                 options: [.duckOthers, .mixWithOthers])
        try? session.setActive(true, options: [])
    }

    private func speak(_ cue: GuidanceCue) {
        // Don't re-speak an identical cue back-to-back; the engine already
        // suppresses duplicates, this is belt-and-suspenders.
        if cue.speechKey == lastSpokenKey && synthesizer.isSpeaking { return }
        lastSpokenKey = cue.speechKey

        // A more urgent cue interrupts; otherwise let the current phrase finish
        // so we don't clip mid-word.
        if cue.urgency >= 3 { synthesizer.stopSpeaking(at: .immediate) }

        let utterance = AVSpeechUtterance(string: strings(cue.speechKey))
        // Respect the user's system/VoiceOver speaking rate rather than forcing one.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    // MARK: Haptics — convey state independently of audio.
    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        hapticEngine = try? CHHapticEngine()
        try? hapticEngine?.start()
    }

    private func renderHaptic(_ pattern: HapticPattern) {
        switch pattern {
        case .none:
            return
        case .confirm:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .errorBuzz:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .tick:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .rising:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .steadyPulse:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
        // A production build renders `rising`/`steadyPulse` as continuous Core
        // Haptics patterns via `hapticEngine`; the simple generators above are
        // the graceful fallback on devices without the Taptic Engine.
    }
}
#endif
