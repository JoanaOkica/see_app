import Foundation

/// User preferences for the aiming experience. Stored locally only; never synced
/// or transmitted (there is no account in v1). All values are non-sensitive.
public struct Settings: Equatable, Codable {
    /// Master switch for the OPT-IN cloud reader. Off by default (threat model #2).
    public var cloudReaderEnabled: Bool = false
    /// Disclosed ZDR vendor id the user selected, if any.
    public var cloudVendorId: String? = nil

    /// Feedback channel preferences (both on by default; redundant channels).
    public var speechEnabled: Bool = true
    public var hapticsEnabled: Bool = true
    public var earconsEnabled: Bool = true

    /// Verbosity: terse (verbs only) vs. verbose (full sentences) guidance.
    public enum Verbosity: String, Codable { case terse, verbose }
    public var verbosity: Verbosity = .terse

    /// Default disposition after capture. `discard` keeps the strongest privacy
    /// posture; the user can still choose otherwise per capture.
    public var defaultDisposition: CaptureDisposition = .discard

    public init() {}
}

/// Thin, injectable persistence over `UserDefaults` (or any KV store), so the
/// settings/consent screens can be exercised in accessibility tests with an
/// in-memory backing.
public protocol KeyValueStore: AnyObject {
    func data(forKey: String) -> Data?
    func set(_ data: Data?, forKey: String)
}

public final class SettingsStore {
    private let store: KeyValueStore
    private let key = "camera_aiming_coach.settings.v1"

    public init(store: KeyValueStore) {
        self.store = store
    }

    public func load() -> Settings {
        guard let data = store.data(forKey: key),
              let s = try? JSONDecoder().decode(Settings.self, from: data)
        else { return Settings() }
        return s
    }

    public func save(_ settings: Settings) {
        store.set(try? JSONEncoder().encode(settings), forKey: key)
    }
}

/// Adapter over `UserDefaults` for production. Kept as a wrapper (rather than a
/// direct conformance) to avoid colliding with `UserDefaults`' own
/// `data(forKey:)` / `set(_:forKey:)` overloads.
public final class UserDefaultsStore: KeyValueStore {
    private let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    public func data(forKey key: String) -> Data? { defaults.data(forKey: key) }
    public func set(_ data: Data?, forKey key: String) { defaults.set(data, forKey: key) }
}
