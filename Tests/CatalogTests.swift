import XCTest
@testable import Plinth

final class CatalogTests: XCTestCase {
    private var appBundle: Bundle { Bundle(for: AppBundleToken.self) }

    func testBundledCatalogDecodes() throws {
        let products = try CatalogLoader.load(in: appBundle)
        XCTAssertEqual(products.count, 6)
        XCTAssertEqual(Set(products.map(\.id)).count, products.count, "product ids must be unique")
    }

    func testEveryProductHasAVariantWithAValidColor() throws {
        for product in try CatalogLoader.load(in: appBundle) {
            XCTAssertFalse(product.variants.isEmpty, product.id)
            for variant in product.variants {
                XCTAssertNotNil(UInt32(hexString: variant.color), "\(product.id)/\(variant.id)")
            }
        }
    }

    func testEveryProductHasPositiveDimensions() throws {
        for product in try CatalogLoader.load(in: appBundle) {
            let d = product.dimensions
            XCTAssertTrue(d.width > 0 && d.height > 0 && d.depth > 0, product.id)
        }
    }

    func testMissingCatalogThrows() {
        XCTAssertThrowsError(try CatalogLoader.load(named: "nope", in: appBundle)) { error in
            XCTAssertEqual(error as? CatalogLoader.LoadError, .missingResource("nope.json"))
        }
    }

    func testDimensionsFormatting() {
        XCTAssertEqual(Dimensions(width: 32, height: 48, depth: 32).formatted, "32 × 48 × 32 cm")
        XCTAssertEqual(Dimensions.format(12.5), "12.5")
        XCTAssertEqual(Dimensions.format(12.04), "12")
    }

    func testDimensionsInMeters() {
        let m = Dimensions(width: 32, height: 48, depth: 32).meters
        XCTAssertEqual(m.x, 0.32, accuracy: 1e-6)
        XCTAssertEqual(m.y, 0.48, accuracy: 1e-6)
    }

    func testPriceFormatting() throws {
        let lamp = try XCTUnwrap(CatalogLoader.load(in: appBundle).first { $0.id == "lamp-dome" })
        XCTAssertEqual(lamp.formattedPrice, "₹3,499")
    }

    func testHexParsing() {
        XCTAssertEqual(UInt32(hexString: "#C2410C"), 0xC2410C)
        XCTAssertEqual(UInt32(hexString: "c2410c"), 0xC2410C)
        XCTAssertNil(UInt32(hexString: "#C241"))
        XCTAssertNil(UInt32(hexString: "#GGGGGG"))
    }
}
