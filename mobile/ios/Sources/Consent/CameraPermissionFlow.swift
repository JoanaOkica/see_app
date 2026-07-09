import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Models the accessible camera-permission flow.
///
/// The critical rule (threat model #5): a screen reader "swipe past / tap
/// through" must never count as informed consent. The affirmative action is an
/// explicit, clearly-labeled control, and the resulting state is confirmed
/// audibly. This type is pure so the flow logic can be unit- and
/// accessibility-tested without a device.
public enum CameraAuthorization: Equatable {
    case notDetermined
    case authorized
    case denied
    case restricted
}

public protocol CameraAuthorizing: AnyObject {
    var status: CameraAuthorization { get }
    func requestAccess(_ completion: @escaping (CameraAuthorization) -> Void)
}

public struct ConsentScreenModel: Equatable {
    /// Plain-language purpose, front-loaded (a11y guidelines §5). Localization key.
    public let purposeKey: String
    /// What happens to the data — stated before the choice.
    public let dataHandlingKey: String
    /// The explicit affirmative control's label. Must be descriptive, not "OK".
    public let affirmativeLabelKey: String
    /// The decline control's label.
    public let declineLabelKey: String
    /// Spoken confirmation of the resulting state (announced after the choice).
    public let resultAnnouncementKey: String

    public static let cameraPermission = ConsentScreenModel(
        purposeKey: "consent.camera.purpose",           // "Camera-Aiming Coach uses your camera to help you aim. Pictures stay on your phone."
        dataHandlingKey: "consent.camera.dataHandling",  // "No picture is saved or sent unless you choose to."
        affirmativeLabelKey: "consent.camera.allow",     // "Allow camera access"
        declineLabelKey: "consent.camera.decline",       // "Not now"
        resultAnnouncementKey: "consent.camera.granted"  // announced audibly on success
    )
}

public final class CameraPermissionFlow {

    private let authorizer: CameraAuthorizing
    public let model: ConsentScreenModel

    public init(authorizer: CameraAuthorizing,
                model: ConsentScreenModel = .cameraPermission) {
        self.authorizer = authorizer
        self.model = model
    }

    /// The system prompt is requested ONLY after the user activates the explicit
    /// affirmative control — never automatically on screen appear. `onResult`
    /// receives the state plus the localization key to announce audibly.
    public func userDidAffirmativelyRequestAccess(
        onResult: @escaping (_ status: CameraAuthorization, _ announcementKey: String) -> Void
    ) {
        authorizer.requestAccess { status in
            let key: String
            switch status {
            case .authorized: key = self.model.resultAnnouncementKey
            case .denied, .restricted: key = "consent.camera.deniedRecovery"  // audible recovery guidance
            case .notDetermined: key = "consent.camera.tryAgain"
            }
            onResult(status, key)
        }
    }
}

#if canImport(AVFoundation)
/// Production adapter over AVFoundation.
public final class AVCameraAuthorizer: CameraAuthorizing {
    public init() {}
    public var status: CameraAuthorization {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return .authorized
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: return .notDetermined
        @unknown default: return .notDetermined
        }
    }
    public func requestAccess(_ completion: @escaping (CameraAuthorization) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            completion(granted ? .authorized : .denied)
        }
    }
}
#endif
