import XCTest
@testable import Plinth

final class PlinthTests: XCTestCase {
    func testBundleIdentifier() {
        XCTAssertNotNil(Bundle(for: Self.self).bundleIdentifier)
    }
}
