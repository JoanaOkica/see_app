import XCTest
@testable import CameraAimingCoach

final class CameraPermissionFlowTests: XCTestCase {

    private final class FakeAuthorizer: CameraAuthorizing {
        var status: CameraAuthorization
        var requestCount = 0
        let grant: CameraAuthorization
        init(status: CameraAuthorization, grant: CameraAuthorization) {
            self.status = status; self.grant = grant
        }
        func requestAccess(_ completion: @escaping (CameraAuthorization) -> Void) {
            requestCount += 1
            status = grant
            completion(grant)
        }
    }

    func testAccessNotRequestedUntilAffirmativeAction() {
        // Constructing the flow must NOT trigger a system prompt (threat model #5).
        let auth = FakeAuthorizer(status: .notDetermined, grant: .authorized)
        _ = CameraPermissionFlow(authorizer: auth)
        XCTAssertEqual(auth.requestCount, 0)
    }

    func testGrantedAnnouncesConfirmation() {
        let auth = FakeAuthorizer(status: .notDetermined, grant: .authorized)
        let flow = CameraPermissionFlow(authorizer: auth)
        let exp = expectation(description: "result")
        flow.userDidAffirmativelyRequestAccess { status, key in
            XCTAssertEqual(status, .authorized)
            XCTAssertEqual(key, ConsentScreenModel.cameraPermission.resultAnnouncementKey)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
        XCTAssertEqual(auth.requestCount, 1)
    }

    func testDeniedProvidesAudibleRecoveryGuidance() {
        let auth = FakeAuthorizer(status: .notDetermined, grant: .denied)
        let flow = CameraPermissionFlow(authorizer: auth)
        let exp = expectation(description: "result")
        flow.userDidAffirmativelyRequestAccess { status, key in
            XCTAssertEqual(status, .denied)
            XCTAssertEqual(key, "consent.camera.deniedRecovery")
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }
}
