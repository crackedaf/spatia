import RealityKit
import UIKit
import XCTest
@testable import Plinth

/// Serves a fake manifest; can be told to fail a tier.
private struct FakeSource: AssetSource {
    var failing: AssetTier?
    let posterURL: URL
    var tiers = AssetTier.allCases

    func manifest(for product: Product, variant: Variant) async throws -> AssetManifest {
        AssetManifest(
            modelID: "m", variantID: variant.id,
            measuredSize: Dimensions(width: 1, height: 1, depth: 1),
            files: tiers.map { .init(tier: $0, fileName: $0.fileName, bytes: 100, triangles: nil) }
        )
    }

    func fetch(_ tier: AssetTier, of manifest: AssetManifest, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        if tier == failing { throw URLError(.timedOut) }
        progress(1)
        return tier == .poster ? posterURL : URL(fileURLWithPath: "/dev/null/\(tier.fileName)")
    }
}

@MainActor
final class ProgressiveLoaderTests: XCTestCase {
    private var posterURL: URL!
    private let product = Product(
        id: "p", name: "P", category: .lamps, subtitle: "", price: 1,
        dimensions: Dimensions(width: 1, height: 1, depth: 1),
        variants: [Variant(id: "v", name: "V", color: "#000000")], modelID: "m"
    )

    override func setUp() async throws {
        posterURL = FileManager.default.temporaryDirectory.appendingPathComponent("poster-\(UUID()).png")
        let png = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).pngData { _ in }
        try png.write(to: posterURL)
    }

    private func makeLoader(failing: AssetTier? = nil, decoded: @escaping (AssetTier) -> Void = { _ in }) -> ProgressiveModelLoader {
        ProgressiveModelLoader(source: FakeSource(failing: failing, posterURL: posterURL)) { url in
            decoded(url.lastPathComponent == AssetTier.full.fileName ? .full : .preview)
            return Entity()
        }
    }

    func testLoadsEveryTierInOrder() async {
        var order: [AssetTier] = []
        let loader = makeLoader { order.append($0) }
        await loader.load(product: product, variant: product.variants[0])
        XCTAssertEqual(order, [.preview, .full])
        XCTAssertNotNil(loader.poster)
        XCTAssertEqual(loader.loadedTier, .full)
        XCTAssertTrue(loader.isARReady)
        XCTAssertEqual(Set(loader.timings.keys), Set(AssetTier.allCases))
        XCTAssertEqual(loader.fileURLs[.full]?.lastPathComponent, AssetTier.full.fileName)
        XCTAssertNil(loader.errorMessage)
    }

    func testFailedFullTierKeepsThePreview() async {
        let loader = makeLoader(failing: .full)
        await loader.load(product: product, variant: product.variants[0])
        XCTAssertEqual(loader.loadedTier, .preview)
        XCTAssertNotNil(loader.model)
        XCTAssertFalse(loader.isARReady)
        XCTAssertEqual(loader.errorMessage, "Showing a lighter model.")
    }

    func testMissingPosterDoesNotStopTheModel() async {
        let loader = makeLoader(failing: .poster)
        await loader.load(product: product, variant: product.variants[0])
        XCTAssertNil(loader.poster)
        XCTAssertEqual(loader.loadedTier, .full)
    }

    func testSkipsTiersTheManifestDoesNotHave() async {
        var decoded: [AssetTier] = []
        let loader = ProgressiveModelLoader(source: FakeSource(posterURL: posterURL, tiers: [.poster, .full])) { url in
            decoded.append(url.lastPathComponent == AssetTier.full.fileName ? .full : .preview)
            return Entity()
        }
        await loader.load(product: product, variant: product.variants[0])
        XCTAssertEqual(decoded, [.full])
        XCTAssertTrue(loader.isARReady)
        XCTAssertNil(loader.errorMessage)
    }

    func testNeverStepsBackDownATier() {
        let loader = makeLoader()
        let full = Entity(), preview = Entity()
        loader.apply(full, tier: .full)
        loader.apply(preview, tier: .preview)
        XCTAssertTrue(loader.model === full)
        XCTAssertEqual(loader.loadedTier, .full)
    }

    func testTransferTimeModel() {
        XCTAssertEqual(NetworkProfile.instant.transferTime(bytes: 1_000_000), 0)
        XCTAssertEqual(NetworkProfile.slow3G.transferTime(bytes: 50_000), 1.4, accuracy: 1e-9)
    }

    func testThrottledSourceReportsProgressToCompletion() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let catalog = try CatalogLoader.load(in: Bundle(for: AppBundleToken.self))
        let tote = try XCTUnwrap(catalog.first { $0.id == "tote-canvas" })
        let source = LocalAssetSource(baker: AssetBaker(root: root), network: { .fast4G })
        let manifest = try await source.manifest(for: tote, variant: tote.variants[0])

        let recorder = ProgressRecorder()
        let url = try await source.fetch(.preview, of: manifest) { recorder.record($0) }
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(recorder.values.last, 1)
        XCTAssertEqual(recorder.values, recorder.values.sorted(), "progress only moves forward")
    }
}

private final class ProgressRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [Double] = []
    var values: [Double] { lock.withLock { stored } }
    func record(_ value: Double) { lock.withLock { stored.append(value) } }
}
