import Foundation

/// The engine's operating states. See `docs/PRODUCT_SPEC.md` §4.
public enum GuidanceState: String, Equatable {
    case searching    // no target found
    case framing      // target found, needs repositioning
    case quality      // framed, but blur/glare must improve
    case stabilizing  // good pose, confirming steadiness
    case capturing    // confirmed stable → capture one frame
    case handoff      // frame captured, moving to reader
    case error        // pipeline stall / permission loss — never silent
}

/// The fixed, terse instruction vocabulary. Consistency lets expert users react
/// instantly (`docs/ACCESSIBILITY_GUIDELINES.md` §2).
public enum CueKind: String, Equatable {
    case pointAtTarget
    case moveLeft, moveRight, moveUp, moveDown
    case tiltUp, tiltDown, rotateLevel
    case closer, farther
    case reduceGlare
    case holdSteady
    case capturing, captured
    case error
}

/// Haptic pattern conveying state independently of audio (usable sound-off).
public enum HapticPattern: String, Equatable {
    case none, tick, rising, steadyPulse, confirm, errorBuzz
}

/// Optional non-speech audio marking a state transition.
public enum Earcon: String, Equatable {
    case none, targetFound, stabilizing, capture, error
}

/// A single guidance instruction. At most one cue is active at a time.
/// Contract: `mobile/shared/contracts/guidance-cue.schema.json`.
public struct GuidanceCue: Equatable {
    public let state: GuidanceState
    public let kind: CueKind
    /// 0 informational … 3 critical. Higher urgency may interrupt a lower one.
    public let urgency: Int
    public let haptic: HapticPattern
    public let earcon: Earcon

    public init(state: GuidanceState, kind: CueKind, urgency: Int,
                haptic: HapticPattern = .none, earcon: Earcon = .none) {
        self.state = state
        self.kind = kind
        self.urgency = urgency
        self.haptic = haptic
        self.earcon = earcon
    }

    /// Localization key for the spoken text. The presentation layer resolves it
    /// against a string table — text is never hardcoded English (a11y §2).
    public var speechKey: String { "cue.\(kind.rawValue)" }
}
