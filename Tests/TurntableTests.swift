import XCTest
@testable import Spatia

final class TurntableTests: XCTestCase {
    func testHorizontalDragSpins() {
        let start = Turntable(yaw: 0, pitch: 0, zoom: 1)
        let next = Turntable.dragged(from: start, by: CGSize(width: 100, height: 0))
        XCTAssertEqual(next.yaw, 1, accuracy: 1e-6)
        XCTAssertEqual(next.pitch, 0)
    }

    func testPitchIsClamped() {
        let start = Turntable(yaw: 0, pitch: 0, zoom: 1)
        XCTAssertEqual(Turntable.dragged(from: start, by: CGSize(width: 0, height: 10_000)).pitch, Turntable.pitchRange.upperBound)
        XCTAssertEqual(Turntable.dragged(from: start, by: CGSize(width: 0, height: -10_000)).pitch, Turntable.pitchRange.lowerBound)
    }

    func testZoomIsClamped() {
        let start = Turntable(yaw: 0, pitch: 0, zoom: 1)
        XCTAssertEqual(Turntable.pinched(from: start, by: 1.5).zoom, 1.5, accuracy: 1e-6)
        XCTAssertEqual(Turntable.pinched(from: start, by: 100).zoom, Turntable.zoomRange.upperBound)
        XCTAssertEqual(Turntable.pinched(from: start, by: 0.01).zoom, Turntable.zoomRange.lowerBound)
    }

    func testGesturesAreRelativeToTheirStart() {
        let start = Turntable(yaw: 0.5, pitch: 0.1, zoom: 1)
        // Repeated onChanged events report cumulative translation; applying them to the
        // start state (not the previous event) must not accumulate.
        _ = Turntable.dragged(from: start, by: CGSize(width: 50, height: 0))
        let last = Turntable.dragged(from: start, by: CGSize(width: 60, height: 0))
        XCTAssertEqual(last.yaw, 1.1, accuracy: 1e-6)
    }
}
