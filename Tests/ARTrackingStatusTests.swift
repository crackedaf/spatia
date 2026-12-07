import ARKit
import XCTest
@testable import Spatia

final class ARTrackingStatusTests: XCTestCase {
    func testMapsARKitTrackingStates() {
        XCTAssertEqual(ARTrackingStatus(.notAvailable), .starting)
        XCTAssertEqual(ARTrackingStatus(.normal), .normal)
        XCTAssertEqual(ARTrackingStatus(.limited(.initializing)), .initializing)
        XCTAssertEqual(ARTrackingStatus(.limited(.excessiveMotion)), .excessiveMotion)
        XCTAssertEqual(ARTrackingStatus(.limited(.insufficientFeatures)), .insufficientFeatures)
        XCTAssertEqual(ARTrackingStatus(.limited(.relocalizing)), .relocalizing)
    }

    func testNoGuidanceOnceTrackingIsNormalAndPlaced() {
        XCTAssertNil(ARTrackingStatus.normal.guidance(isPlaced: true))
        XCTAssertNil(ARTrackingStatus.initializing.guidance(isPlaced: true))
    }

    func testAsksForASurfaceUntilPlaced() {
        XCTAssertEqual(
            ARTrackingStatus.normal.guidance(isPlaced: false),
            "Move your phone slowly to find the floor or a table."
        )
    }

    func testLimitedTrackingAlwaysExplainsItself() {
        let limited: [ARTrackingStatus] = [.starting, .excessiveMotion, .insufficientFeatures, .relocalizing, .interrupted]
        for status in limited {
            XCTAssertNotNil(status.guidance(isPlaced: true), "\(status)")
            XCTAssertNotNil(status.guidance(isPlaced: false), "\(status)")
        }
    }

    func testProductHiddenWhileThePhonesPositionIsUnknown() {
        XCTAssertFalse(ARTrackingStatus.starting.showsProduct)
        XCTAssertFalse(ARTrackingStatus.relocalizing.showsProduct)
        XCTAssertFalse(ARTrackingStatus.interrupted.showsProduct)
    }

    func testProductStaysVisibleThroughBriefTrackingTrouble() {
        XCTAssertTrue(ARTrackingStatus.normal.showsProduct)
        XCTAssertTrue(ARTrackingStatus.excessiveMotion.showsProduct)
        XCTAssertTrue(ARTrackingStatus.insufficientFeatures.showsProduct)
    }

    func testOffersPlaceAgainOnlyWhileRelocalizing() {
        XCTAssertTrue(ARTrackingStatus.relocalizing.offersPlaceAgain)
        let others: [ARTrackingStatus] = [.starting, .normal, .initializing, .excessiveMotion, .insufficientFeatures, .interrupted]
        XCTAssertFalse(others.contains { $0.offersPlaceAgain })
    }
}
