import XCTest
@testable import Spatia

final class DeepLinkTests: XCTestCase {
    func testProductLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "spatia://product/lamp-dome")!), .product(id: "lamp-dome"))
    }

    func testProductInARLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "spatia://product/chair-lounge/ar")!), .productInAR(id: "chair-lounge"))
    }

    func testSellLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "spatia://sell")!), .sell)
    }

    func testRejectsOtherSchemesAndShapes() {
        XCTAssertNil(DeepLink(url: URL(string: "https://product/lamp-dome")!))
        XCTAssertNil(DeepLink(url: URL(string: "spatia://product")!))
        XCTAssertNil(DeepLink(url: URL(string: "spatia://cart")!))
    }

    func testRoundTrip() {
        for link in [DeepLink.product(id: "chair-lounge"), .productInAR(id: "tote-canvas"), .sell] {
            XCTAssertEqual(DeepLink(url: link.url), link)
        }
    }
}
