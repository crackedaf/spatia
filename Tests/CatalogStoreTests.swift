import XCTest
@testable import Plinth

final class CatalogStoreTests: XCTestCase {
    private func makeStore() throws -> CatalogStore {
        CatalogStore(products: try CatalogLoader.load(in: Bundle(for: AppBundleToken.self)))
    }

    func testNoFiltersShowsEverything() throws {
        let store = try makeStore()
        XCTAssertEqual(store.visibleProducts.count, store.products.count)
    }

    func testCategoryFilter() throws {
        let store = try makeStore()
        store.selectedCategory = .chairs
        XCTAssertEqual(Set(store.visibleProducts.map(\.id)), ["chair-lounge", "stool-counter"])
    }

    func testSearchIsCaseInsensitiveAndMatchesSubtitle() throws {
        let store = try makeStore()
        store.query = "  CANVAS "
        XCTAssertEqual(store.visibleProducts.map(\.id), ["tote-canvas"])
        store.query = "stoneware"
        XCTAssertEqual(store.visibleProducts.map(\.id), ["planter-ceramic"])
    }

    func testSearchAndCategoryCombine() throws {
        let store = try makeStore()
        store.selectedCategory = .lamps
        store.query = "kettle"
        XCTAssertTrue(store.visibleProducts.isEmpty)
    }

    func testCategoriesOnlyListThoseInUse() {
        let store = CatalogStore(products: [])
        XCTAssertTrue(store.categories.isEmpty)
    }
}
