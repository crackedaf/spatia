import XCTest
@testable import Spatia

final class CaptureMethodTests: XCTestCase {
    private let lidarPhone = DeviceCapabilities(hasCamera: true, supportsObjectCapture: true)
    private let plainPhone = DeviceCapabilities(hasCamera: true, supportsObjectCapture: false)
    private let simulator = DeviceCapabilities(hasCamera: false, supportsObjectCapture: false)

    func testObjectCaptureNeedsLiDAR() {
        XCTAssertTrue(lidarPhone.availability(of: .objectCapture).isAvailable)
        XCTAssertEqual(plainPhone.availability(of: .objectCapture), .unavailable(reason: "Needs an iPhone or iPad with LiDAR"))
    }

    func testShapeAndPhotosWorksEverywhere() {
        for device in [lidarPhone, plainPhone, simulator] {
            XCTAssertTrue(device.availability(of: .shapeAndPhotos).isAvailable)
            XCTAssertTrue(device.availability(of: .uploadFile).isAvailable)
        }
        XCTAssertEqual(simulator.availability(of: .shapeAndPhotos), .available(note: "Uses photos from your library on this device"))
    }

    func testRecommendationPrefersObjectCaptureWhenSupported() {
        XCTAssertEqual(lidarPhone.recommendedMethod, .objectCapture)
        XCTAssertEqual(plainPhone.recommendedMethod, .shapeAndPhotos)
    }

    func testRecommendedMethodIsAlwaysAvailable() {
        for device in [lidarPhone, plainPhone, simulator] {
            XCTAssertTrue(device.availability(of: device.recommendedMethod).isAvailable)
        }
    }

    func testDraftNeedsNameAndPrice() {
        var draft = ListingDraft()
        XCTAssertFalse(draft.isComplete)
        draft.name = "  "
        draft.price = 999
        XCTAssertFalse(draft.isComplete)
        draft.name = "Spice Jar"
        XCTAssertTrue(draft.isComplete)
    }
}
