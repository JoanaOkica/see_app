import SwiftUI
import CameraAimingCoach

/// Accessible camera-consent screen. Reading order: purpose → data handling →
/// explicit choice. The system prompt is requested ONLY when the user activates
/// the affirmative control (threat model #5), and the result is announced
/// audibly. Accessibility identifiers match `Tests/AccessibilityTests`.
struct ConsentView: View {
    @State private var announcement: String = ""

    private let flow = CameraPermissionFlow(authorizer: AVCameraAuthorizer())
    private let model = ConsentScreenModel.cameraPermission

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(NSLocalizedString(model.purposeKey, comment: "consent purpose"))
                .font(.title3)
                .accessibilityIdentifier(model.purposeKey)

            Text(NSLocalizedString(model.dataHandlingKey, comment: "data handling"))
                .accessibilityIdentifier(model.dataHandlingKey)

            Button(NSLocalizedString(model.affirmativeLabelKey, comment: "allow")) {
                flow.userDidAffirmativelyRequestAccess { _, key in
                    let text = NSLocalizedString(key, comment: "result")
                    announcement = text
                    UIAccessibility.post(notification: .announcement, argument: text)
                }
            }
            .accessibilityIdentifier(model.affirmativeLabelKey)

            Button(NSLocalizedString(model.declineLabelKey, comment: "decline")) { }
                .accessibilityIdentifier(model.declineLabelKey)

            // Live region so the outcome is announced (never a silent success).
            Text(announcement)
                .accessibilityIdentifier(model.resultAnnouncementKey)
                .accessibilityAddTraits(.updatesFrequently)
        }
        .padding()
    }
}
