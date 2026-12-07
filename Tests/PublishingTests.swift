import XCTest
@testable import Spatia

final class PublishingTests: XCTestCase {
    private var listingsURL: URL!

    override func setUp() {
        listingsURL = FileManager.default.temporaryDirectory.appendingPathComponent("listings-\(UUID()).json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: listingsURL)
    }

    private func manifest(id: String = "listing-abc") -> AssetManifest {
        AssetManifest(
            modelID: id, variantID: "default",
            measuredSize: Dimensions(width: 10.04, height: 14.96, depth: 7.5),
            files: [.init(tier: .full, fileName: "full.usdz", bytes: 1, triangles: 12)]
        )
    }

    private let draft = ListingDraft(name: " Chai Tin ", subtitle: "250 g", category: .kitchen, price: 449)

    func testPublishedListingUsesTheMeasuredSize() throws {
        let store = CatalogStore(products: [], listingsURL: listingsURL)
        let product = try store.publish(draft, manifest: manifest())
        XCTAssertEqual(product.dimensions, Dimensions(width: 10, height: 15, depth: 7.5))
        XCTAssertEqual(product.name, "Chai Tin")
        XCTAssertEqual(product.modelID, "listing-abc")
    }

    func testListingsLeadTheCatalogAndSurviveARelaunch() throws {
        let bundled = try CatalogLoader.load(in: Bundle(for: AppBundleToken.self))
        try CatalogStore(products: bundled, listingsURL: listingsURL).publish(draft, manifest: manifest())

        let relaunched = CatalogStore(products: bundled, listingsURL: listingsURL)
        XCTAssertEqual(relaunched.products.first?.id, "listing-abc")
        XCTAssertEqual(relaunched.products.count, bundled.count + 1)
        XCTAssertNotNil(relaunched.product(id: "listing-abc"))
    }

    func testRepublishingReplacesTheListing() throws {
        let store = CatalogStore(products: [], listingsURL: listingsURL)
        try store.publish(draft, manifest: manifest())
        var renamed = draft
        renamed.name = "Chai Tin, large"
        try store.publish(renamed, manifest: manifest())
        XCTAssertEqual(store.published.map(\.name), ["Chai Tin, large"])
    }

    func testListingAssetsLiveOutsideTheCache() async {
        let draft = ListingDraft()
        let id = AssetBaker.listingModelID(for: draft)
        XCTAssertTrue(id.hasPrefix(AssetBaker.listingPrefix))
        XCTAssertTrue(AssetBaker.forModel(id) === AssetBaker.listings)
        XCTAssertTrue(AssetBaker.forModel("lamp-dome") === AssetBaker.shared)
        let listingRoot = await AssetBaker.listings.root.path
        XCTAssertFalse(listingRoot.contains("/Caches/"))
    }
}
