import Foundation

/// The heart of Camera-Aiming Coach.
///
/// `GuidanceEngine` is a **pure** state machine: it consumes a stream of
/// `FrameMetrics` and emits at most one `GuidanceCue` per update. It has *no*
/// dependency on the camera, Vision, speech, or haptics — that is deliberate:
///
/// - It makes the "capturing" decision auditable and fully unit-testable
///   (threat model #6 — misleading confidence).
/// - It lets iOS and Android share identical decision logic in intent.
/// - It keeps pixels out of the decision path (only derived scalars enter).
///
/// The engine prioritizes the single highest-impact correction, holds a cue
/// long enough to avoid chatter (hysteresis), requires several consecutive good
/// frames before confirming capture, and never enters a silent dead state — a
/// stalled pipeline surfaces as an audible `ERROR`.
///
/// Threading: callers should drive `update(with:)` from a single serial queue
/// (the camera output queue). The engine holds no locks.
public final class GuidanceEngine {

    public private(set) var state: GuidanceState = .searching
    public let thresholds: GuidanceThresholds

    /// Emitted by `update` when the active cue should change. `nil` means "keep
    /// doing what you're doing" — do not re-speak the current cue.
    public typealias Output = GuidanceCue?

    // Internal bookkeeping
    private var currentCue: GuidanceCue?
    private var lastCueChangeMs: Double = -.greatestFiniteMagnitude
    private var lastFrameMs: Double?
    private var consecutiveStableFrames = 0
    private var didHandOff = false

    public init(thresholds: GuidanceThresholds = GuidanceThresholds()) {
        self.thresholds = thresholds
    }

    /// Reset to the initial searching state (e.g., after a capture/handoff or
    /// when the user restarts aiming).
    public func reset() {
        state = .searching
        currentCue = nil
        lastCueChangeMs = -.greatestFiniteMagnitude
        lastFrameMs = nil
        consecutiveStableFrames = 0
        didHandOff = false
    }

    /// Feed one frame's metrics. Returns a new cue to present, or `nil` to hold.
    @discardableResult
    public func update(with m: FrameMetrics) -> Output {
        lastFrameMs = m.timestampMs

        // Once we've decided to capture, we stay in capturing/handoff until reset.
        if state == .capturing || state == .handoff { return nil }

        let desired = evaluate(m)
        return transition(to: desired, atMs: m.timestampMs)
    }

    /// Call periodically (e.g., on a timer) with the current clock so a stalled
    /// vision pipeline never leaves the user in silence (threat model #13).
    /// Returns an error cue if the pipeline has stalled, else `nil`.
    @discardableResult
    public func checkWatchdog(nowMs: Double) -> Output {
        guard let last = lastFrameMs else { return nil }
        if state == .handoff { return nil }
        if nowMs - last > thresholds.pipelineStallMs {
            return transition(to: errorCue, atMs: nowMs, force: true)
        }
        return nil
    }

    /// Called by the capture layer once the single frame has been grabbed, so
    /// the engine can announce handoff and stop guiding.
    @discardableResult
    public func markCaptured(atMs: Double) -> Output {
        didHandOff = true
        return transition(
            to: GuidanceCue(state: .handoff, kind: .captured, urgency: 2,
                            haptic: .confirm, earcon: .capture),
            atMs: atMs, force: true)
    }

    // MARK: - Decision logic

    /// Map current metrics to the cue we *want* to be presenting, applying the
    /// highest-impact-first priority order.
    private func evaluate(_ m: FrameMetrics) -> GuidanceCue {
        // 1. No target → searching.
        guard m.targetFound else {
            consecutiveStableFrames = 0
            return GuidanceCue(state: .searching, kind: .pointAtTarget, urgency: 1)
        }

        // Apply hysteresis to framing gates once we're past searching, so a
        // metric hovering on a boundary doesn't oscillate.
        let framed = isFramed(m)

        // 2. Framing corrections take priority over quality: no point nagging
        //    about glare on a target that's half out of frame.
        if !framed {
            consecutiveStableFrames = 0
            return framingCue(m)
        }

        // 3. Quality gates (blur, glare).
        if m.blurScore >= gate(thresholds.maxBlurScore) {
            consecutiveStableFrames = 0
            return GuidanceCue(state: .quality, kind: .holdSteady, urgency: 2,
                               haptic: .steadyPulse)
        }
        if m.glareRatio >= gate(thresholds.maxGlareRatio) {
            consecutiveStableFrames = 0
            return GuidanceCue(state: .quality, kind: .reduceGlare, urgency: 2,
                               haptic: .tick)
        }

        // 4. Everything passes. Require the device to be held steady across
        //    several consecutive frames before we commit (conservative capture).
        if m.motion <= thresholds.steadyMotion {
            consecutiveStableFrames += 1
        } else {
            consecutiveStableFrames = 0
        }

        if consecutiveStableFrames >= thresholds.stableFramesToCapture {
            return GuidanceCue(state: .capturing, kind: .capturing, urgency: 3,
                               haptic: .confirm, earcon: .capture)
        }

        return GuidanceCue(state: .stabilizing, kind: .holdSteady, urgency: 2,
                           haptic: .steadyPulse, earcon: .stabilizing)
    }

    /// Is the target adequately framed (coverage, centering, distance, skew)?
    private func isFramed(_ m: FrameMetrics) -> Bool {
        guard m.edgeCoverage >= thresholds.minEdgeCoverage else { return false }
        // Once we're actively stabilizing, widen the centering dead-zone by the
        // hysteresis factor so tiny drift doesn't kick us back to "move left".
        let tol = (state == .stabilizing || state == .capturing)
            ? thresholds.centeredTolerance * thresholds.hysteresis
            : thresholds.centeredTolerance
        let centered = abs(m.framingOffset.x) <= tol && abs(m.framingOffset.y) <= tol
        let distanceOK = m.fillRatio >= thresholds.minFillRatio &&
                         m.fillRatio <= thresholds.maxFillRatio
        let level = abs(m.skewAngle) <= thresholds.maxSkewDegrees
        return centered && distanceOK && level
    }

    /// Pick the single most useful framing correction. Order: get it in frame &
    /// distance right, then centering, then leveling.
    private func framingCue(_ m: FrameMetrics) -> GuidanceCue {
        // Distance first — if the target is too small, OCR can't work regardless.
        if m.fillRatio < thresholds.minFillRatio {
            return GuidanceCue(state: .framing, kind: .closer, urgency: 2, haptic: .rising)
        }
        if m.fillRatio > thresholds.maxFillRatio {
            return GuidanceCue(state: .framing, kind: .farther, urgency: 2, haptic: .tick)
        }

        // Centering — correct the larger axis offset first.
        let tol = thresholds.centeredTolerance
        if abs(m.framingOffset.x) > tol || abs(m.framingOffset.y) > tol {
            if abs(m.framingOffset.x) >= abs(m.framingOffset.y) {
                // Target to the right of center → user should move phone right.
                return GuidanceCue(state: .framing,
                                   kind: m.framingOffset.x > 0 ? .moveRight : .moveLeft,
                                   urgency: 2, haptic: .tick)
            } else {
                return GuidanceCue(state: .framing,
                                   kind: m.framingOffset.y > 0 ? .moveDown : .moveUp,
                                   urgency: 2, haptic: .tick)
            }
        }

        // Skew / leveling — express as a tilt the user can act on.
        if abs(m.skewAngle) > thresholds.maxSkewDegrees {
            return GuidanceCue(state: .framing, kind: .rotateLevel, urgency: 2, haptic: .tick)
        }

        // Coverage low but nothing else obvious → nudge closer as a safe default.
        return GuidanceCue(state: .framing, kind: .closer, urgency: 2, haptic: .rising)
    }

    private var errorCue: GuidanceCue {
        GuidanceCue(state: .error, kind: .error, urgency: 3,
                    haptic: .errorBuzz, earcon: .error)
    }

    /// Relax a "max" gate by the hysteresis factor once we're already inside a
    /// framed/quality state, to avoid oscillation at the boundary.
    private func gate(_ base: Double) -> Double {
        (state == .stabilizing || state == .quality) ? base * thresholds.hysteresis : base
    }

    // MARK: - Transition + hysteresis

    /// Apply a desired cue, honoring the minimum-hold time so cues don't chatter.
    /// Returns the cue to present, or `nil` if nothing should change right now.
    private func transition(to desired: GuidanceCue, atMs: Double, force: Bool = false) -> Output {
        state = desired.state

        guard let active = currentCue else {
            return commit(desired, atMs: atMs)
        }

        if active == desired { return nil } // identical → hold, don't re-speak

        let heldLongEnough = (atMs - lastCueChangeMs) >= thresholds.minCueHoldMs
        let moreUrgent = desired.urgency > active.urgency

        // A more urgent cue (e.g. capturing, error) interrupts immediately.
        // A same-or-lower urgency cue must wait out the hold window to prevent
        // flip-flopping between, say, "left" and "right" on sensor jitter.
        if force || moreUrgent || heldLongEnough {
            return commit(desired, atMs: atMs)
        }
        return nil
    }

    private func commit(_ cue: GuidanceCue, atMs: Double) -> GuidanceCue {
        currentCue = cue
        lastCueChangeMs = atMs
        return cue
    }
}
