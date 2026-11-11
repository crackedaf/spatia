import XCTest
@testable import Plinth

final class CaptureGuideTests: XCTestCase {
    func testPassesRunInOrder() {
        var passes = CapturePasses()
        XCTAssertEqual(passes.current, .eyeLevel)
        XCTAssertFalse(passes.canFinish)
        XCTAssertEqual(passes.advance(), .fromAbove)
        XCTAssertTrue(passes.canFinish)
        XCTAssertEqual(passes.advance(), .flipped)
        XCTAssertTrue(passes.isLastPass)
        XCTAssertNil(passes.advance())
        XCTAssertEqual(passes.completed, [.eyeLevel, .fromAbove, .flipped])
    }

    func testCompletingTwiceIsHarmless() {
        var passes = CapturePasses()
        passes.completeCurrent()
        passes.completeCurrent()
        XCTAssertEqual(passes.completed, [.eyeLevel])
    }

    func testStatus() {
        var passes = CapturePasses()
        passes.advance()
        XCTAssertEqual(passes.status(of: .eyeLevel), .done)
        XCTAssertEqual(passes.status(of: .fromAbove), .active)
        XCTAssertEqual(passes.status(of: .flipped), .upcoming)
    }

    func testLightingProblemsWinOverFraming() {
        XCTAssertEqual(CaptureHint.mostImportant(of: [.tooFar, .tooDark, .movingTooFast]), .tooDark)
        XCTAssertEqual(CaptureHint.mostImportant(of: [.overCapturing, .tooClose]), .tooClose)
        XCTAssertNil(CaptureHint.mostImportant(of: []))
    }
}
