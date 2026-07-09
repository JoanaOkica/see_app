import SwiftUI
import CameraAimingCoach

/// App shell. The visual layer is intentionally minimal — audio and haptics are
/// the primary interface (docs/ACCESSIBILITY_GUIDELINES.md). The camera preview
/// exists mainly for sighted assistants and low-vision users with residual sight;
/// the app is fully operable eyes-free.
@main
struct CameraAimingCoachApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    // Routed to the consent screen directly under UI test (see AccessibilityTests).
    private var isConsentUITest: Bool {
        CommandLine.arguments.contains("-uitest_consent")
    }

    var body: some View {
        if isConsentUITest {
            ConsentView()
        } else {
            AimingView()
        }
    }
}
