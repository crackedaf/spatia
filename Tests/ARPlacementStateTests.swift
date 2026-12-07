import XCTest
@testable import Spatia

final class ARPlacementStateTests: XCTestCase {
    func testStartsLockedAtTrueSize() {
        let state = ARPlacementState()
        XCTAssertTrue(state.isScaleLocked)
        XCTAssertEqual(state.scale, 1)
        XCTAssertEqual(state.scaleLabel, "True size · 100%")
    }

    func testPinchIsIgnoredWhileLocked() {
        XCTAssertEqual(ARPlacementState().pinched(from: 1, by: 1.8), 1)
    }

    func testPinchScalesWhenUnlockedWithinLimits() {
        var state = ARPlacementState()
        state.toggleScaleLock()
        XCTAssertEqual(state.pinched(from: 1, by: 1.12), 1.12, accuracy: 1e-6)
        XCTAssertEqual(state.pinched(from: 1, by: 10), ARPlacementState.scaleRange.upperBound)
        XCTAssertEqual(state.pinched(from: 1, by: 0.1), ARPlacementState.scaleRange.lowerBound)
    }

    func testRelockingSnapsBackToTrueSize() {
        var state = ARPlacementState()
        state.toggleScaleLock()
        state.scale = 1.4
        XCTAssertEqual(state.scaleLabel, "Free scale · 140%")
        state.toggleScaleLock()
        XCTAssertEqual(state.scale, 1)
        XCTAssertEqual(state.scaleLabel, "True size · 100%")
    }

    func testRotationWraps() {
        var state = ARPlacementState()
        for _ in 0..<9 { state.rotate(by: .pi / 4) }
        XCTAssertEqual(state.yaw, .pi / 4, accuracy: 1e-5)
    }
}
