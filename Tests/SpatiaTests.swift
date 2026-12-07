import XCTest
@testable import Spatia

final class SpatiaTests: XCTestCase {
    func testBundleIdentifier() {
        XCTAssertNotNil(Bundle(for: Self.self).bundleIdentifier)
    }
}
