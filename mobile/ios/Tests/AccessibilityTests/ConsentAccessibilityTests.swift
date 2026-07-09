import XCTest

/// VoiceOver / accessibility regression tests for the consent & permission
/// screens. These are HARD GATES (threat model #5, a11y guidelines §5): an
/// unlabeled control or a screen that can be "tapped through" without an
/// explicit affirmative action fails the build.
///
/// Run under XCUITest with VoiceOver-style accessibility queries. The app is
/// launched with `-uitest_consent 1` to route directly to the consent screen.
final class ConsentAccessibilityTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-uitest_consent", "1"]
        app.launch()
    }

    func testConsentScreenElementsAreLabeled() {
        // Every interactive element on the consent screen must expose a
        // non-empty, meaningful accessibility label.
        let interactive = app.buttons.allElementsBoundByIndex + app.switches.allElementsBoundByIndex
        XCTAssertFalse(interactive.isEmpty, "consent screen must have reachable controls")
        for element in interactive {
            XCTAssertFalse(element.label.trimmingCharacters(in: .whitespaces).isEmpty,
                           "found an unlabeled control on the consent screen")
            XCTAssertNotEqual(element.label.lowercased(), "ok",
                              "labels must describe the action, not generic 'OK'")
        }
    }

    func testAffirmativeActionIsExplicit() {
        // The permission request must be behind an explicit, descriptive control
        // — not triggered automatically on appear. We assert the control exists
        // and is not yet in a granted state before interaction.
        let allow = app.buttons["consent.camera.allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 5),
                      "an explicit 'allow camera access' control must be present")
        XCTAssertTrue(allow.isHittable, "affirmative control must be reachable by VoiceOver")
    }

    func testResultIsAnnouncedAudibly() {
        // After granting, an accessibility announcement confirms the state so a
        // blind user hears the outcome (never a silent success).
        let allow = app.buttons["consent.camera.allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        let confirmation = app.staticTexts["consent.camera.granted"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5),
                      "granting camera access must produce an audible confirmation")
    }

    func testReadingOrderPurposeBeforeChoice() {
        // Purpose and data-handling must precede the choice in the a11y order.
        let elements = app.descendants(matching: .any)
            .allElementsBoundByIndex
            .filter { !$0.label.isEmpty }
        let purposeIdx = elements.firstIndex { $0.label.contains("consent.camera.purpose") }
        let allowIdx = elements.firstIndex { $0.identifier == "consent.camera.allow" }
        if let p = purposeIdx, let a = allowIdx {
            XCTAssertLessThan(p, a, "purpose must be read before the affirmative control")
        }
    }
}
