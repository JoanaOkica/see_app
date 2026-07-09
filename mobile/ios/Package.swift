// swift-tools-version:5.9
import PackageDescription

// SwiftPM package for the on-device logic of Camera-Aiming Coach.
//
// The full app is built with the Xcode project (CameraAimingCoach.xcodeproj),
// which adds the SwiftUI/UIKit shell, camera entitlements, and the XCUITest
// accessibility target. This package exists so the *pure, platform-agnostic*
// core — the Guidance Engine, capture/handoff invariants, EXIF sanitizer, and
// consent-flow logic — builds and its unit/security tests run in CI on a plain
// macOS runner without provisioning (see .github/workflows/ci.yml).
let package = Package(
    name: "CameraAimingCoach",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "CameraAimingCoach", targets: ["CameraAimingCoach"])
    ],
    targets: [
        .target(
            name: "CameraAimingCoach",
            path: "Sources"
        ),
        .testTarget(
            name: "CameraAimingCoachTests",
            dependencies: ["CameraAimingCoach"],
            path: "Tests",
            // XCUITest accessibility tests require an app host and are run via
            // xcodebuild against the .xcodeproj, not SwiftPM.
            exclude: ["AccessibilityTests"]
        )
    ]
)
