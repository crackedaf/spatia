import XCTest
@testable import Plinth

final class DeepLinkTests: XCTestCase {
    func testProductLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "plinth://product/lamp-dome")!), .product(id: "lamp-dome"))
    }

    func testProductInARLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "plinth://product/chair-lounge/ar")!), .productInAR(id: "chair-lounge"))
    }

    func testSellLink() {
        XCTAssertEqual(DeepLink(url: URL(string: "plinth://sell")!), .sell)
    }

    func testRejectsOtherSchemesAndShapes() {
        XCTAssertNil(DeepLink(url: URL(string: "https://product/lamp-dome")!))
        XCTAssertNil(DeepLink(url: URL(string: "plinth://product")!))
        XCTAssertNil(DeepLink(url: URL(string: "plinth://cart")!))
    }

    func testRoundTrip() {
        for link in [DeepLink.product(id: "chair-lounge"), .productInAR(id: "tote-canvas"), .sell] {
            XCTAssertEqual(DeepLink(url: link.url), link)
        }
    }
}
