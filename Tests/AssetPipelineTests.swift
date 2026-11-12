import XCTest
import RealityKit
@testable import Plinth

final class AssetPipelineTests: XCTestCase {
    private var tempRoot: URL!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempRoot)
    }

    private func catalog() throws -> [Product] {
        try CatalogLoader.load(in: Bundle(for: AppBundleToken.self))
    }

    func testBakeWritesEveryTierAndAManifest() async throws {
        let lamp = try XCTUnwrap(catalog().first { $0.id == "lamp-dome" })
        let baker = AssetBaker(root: tempRoot)
        let manifest = try await baker.bake(product: lamp, variant: lamp.variants[0])

        XCTAssertEqual(manifest.files.map(\.tier), [.poster, .preview, .full])
        let dir = await baker.directory(modelID: "lamp-dome", variantID: "rust")
        for file in manifest.files {
            let url = dir.appendingPathComponent(file.fileName)
            XCTAssertEqual(try AssetBaker.fileSize(url), file.bytes, file.fileName)
            XCTAssertGreaterThan(file.bytes, 0, file.fileName)
        }
        XCTAssertEqual(try AssetManifest.read(from: dir), manifest)
        XCTAssertEqual(manifest.measuredSize.width, 32, accuracy: 0.1)
        XCTAssertEqual(manifest.measuredSize.height, 48, accuracy: 0.1)
    }

    func testSecondBakeIsServedFromCache() async throws {
        let tote = try XCTUnwrap(catalog().first { $0.id == "tote-canvas" })
        let baker = AssetBaker(root: tempRoot)
        let first = try await baker.bake(product: tote, variant: tote.variants[0])
        let dir = await baker.directory(modelID: "tote-canvas", variantID: tote.variants[0].id)
        try FileManager.default.removeItem(at: dir.appendingPathComponent("full.usdz"))
        let second = try await baker.bake(product: tote, variant: tote.variants[0])
        XCTAssertEqual(first, second, "a manifest on disk short-circuits baking")
    }

    @MainActor
    func testExportedUSDZLoadsInRealityKitAtTrueSize() async throws {
        let chair = try XCTUnwrap(catalog().first { $0.id == "chair-lounge" })
        let manifest = try await AssetBaker(root: tempRoot).bake(product: chair, variant: chair.variants[0])
        let url = tempRoot.appendingPathComponent("chair-lounge/\(chair.variants[0].id)/\(try XCTUnwrap(manifest.file(for: .full)).fileName)")
        let entity = try await Entity(contentsOf: url)
        let extents = entity.visualBounds(relativeTo: nil).extents
        XCTAssertEqual(extents.x, 0.72, accuracy: 0.002)
        XCTAssertEqual(extents.y, 0.78, accuracy: 0.002)
        XCTAssertEqual(extents.z, 0.80, accuracy: 0.002)
    }

    /// Measured, not assumed: every demo asset must fit its tier budget.
    func testDemoAssetsStayWithinBudgets() async throws {
        let baker = AssetBaker(root: tempRoot)
        for product in try catalog() {
            let manifest = try await baker.bake(product: product, variant: product.variants[0])
            for line in BudgetLine.lines(for: manifest) {
                XCTAssertEqual(line.isWithinBudget, true, "\(product.id) \(line.tier): \(line.actual ?? -1) B > \(line.budget) B")
            }
        }
    }

    /// The manifest measures the exported full model; it must agree with what the catalog promises.
    func testMeasuredSizeMatchesTheCatalogForEveryProduct() async throws {
        let baker = AssetBaker(root: tempRoot)
        for product in try catalog() {
            let measured = try await baker.bake(product: product, variant: product.variants[0]).measuredSize
            XCTAssertEqual(measured.width, product.dimensions.width, accuracy: 0.1, product.id)
            XCTAssertEqual(measured.height, product.dimensions.height, accuracy: 0.1, product.id)
            XCTAssertEqual(measured.depth, product.dimensions.depth, accuracy: 0.1, product.id)
        }
    }

    /// Object Capture output and uploads arrive as one USDZ; ingest must measure it and
    /// add a poster, without inventing a preview tier.
    func testIngestingAFinishedUSDZ() async throws {
        let source = tempRoot.appendingPathComponent("source.usdz")
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        let stool = try XCTUnwrap(DemoModelFactory.make(modelID: "stool-counter", color: 0x1F1F24, detail: .full))
        try USDZExporter.export(stool, to: source)

        let manifest = try await AssetBaker(root: tempRoot).ingest(modelID: "listing-x", variantID: "default", usdzAt: source)
        XCTAssertEqual(manifest.files.map(\.tier), [.poster, .full])
        XCTAssertNil(manifest.file(for: .preview))
        XCTAssertEqual(manifest.measuredSize.width, 36, accuracy: 0.1)
        XCTAssertEqual(manifest.measuredSize.height, 65, accuracy: 0.1)
        XCTAssertEqual(manifest.file(for: .full)?.triangles, stool.triangleCount)
        XCTAssertEqual(BudgetLine.lines(for: manifest).first { $0.tier == .preview }?.isWithinBudget, nil)
    }

    func testBudgetLinesWithoutAManifestAreUnjudged() {
        let lines = BudgetLine.lines(for: nil)
        XCTAssertEqual(lines.map(\.tier), AssetTier.allCases)
        XCTAssertTrue(lines.allSatisfy { $0.actual == nil && $0.isWithinBudget == nil })
    }

    func testBudgetLineJudgement() {
        XCTAssertEqual(BudgetLine(tier: .preview, budget: 100, actual: 100).isWithinBudget, true)
        XCTAssertEqual(BudgetLine(tier: .preview, budget: 100, actual: 101).isWithinBudget, false)
    }

    func testTierOrder() {
        XCTAssertEqual(AssetTier.allCases.sorted(), [.poster, .preview, .full])
    }
}
