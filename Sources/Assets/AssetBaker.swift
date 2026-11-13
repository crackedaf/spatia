import Foundation
import RealityKit

/// Produces the poster, preview and full files for a product variant and records
/// their measured sizes in a manifest. Results are cached on disk by variant.
actor AssetBaker {
    enum BakeError: Error, Equatable {
        case noModel(String)
    }

    /// Demo catalog assets. They can be rebuilt at any time, so they live in Caches.
    static let shared = AssetBaker()

    /// Seller listings. These can't be rebuilt without the seller, so they live in
    /// Application Support, which the system never purges.
    static let listings = AssetBaker(root: URL.applicationSupportDirectory.appendingPathComponent("Listings", isDirectory: true))

    /// Prefix that marks a model as a seller listing rather than a demo product.
    static let listingPrefix = "listing-"

    static func forModel(_ modelID: String) -> AssetBaker {
        modelID.hasPrefix(listingPrefix) ? .listings : .shared
    }

    static func listingModelID(for draft: ListingDraft) -> String {
        listingPrefix + draft.id.uuidString.lowercased()
    }

    let root: URL

    init(root: URL = AssetBaker.defaultRoot) {
        self.root = root
    }

    static var defaultRoot: URL {
        URL.cachesDirectory.appendingPathComponent("Assets", isDirectory: true)
    }

    func directory(modelID: String, variantID: String) -> URL {
        root.appendingPathComponent(modelID, isDirectory: true).appendingPathComponent(variantID, isDirectory: true)
    }

    /// Returns the cached manifest for a catalog product, baking the files first if needed.
    func bake(product: Product, variant: Variant) throws -> AssetManifest {
        guard let modelID = product.modelID else { throw BakeError.noModel(product.id) }
        let color = UInt32(hexString: variant.color) ?? 0x16161A
        return try bake(modelID: modelID, variantID: variant.id) { detail in
            DemoModelFactory.make(modelID: modelID, color: color, detail: detail)
        }
    }

    /// Bakes poster, preview and full files from any model source (demo products,
    /// seller shapes) and records what was produced.
    ///
    /// - Parameter make: builds the model at a detail level, or nil if it can't.
    func bake(
        modelID: String,
        variantID: String,
        replacingCache: Bool = false,
        make: (LevelOfDetail) throws -> ModelDescription?
    ) throws -> AssetManifest {
        let dir = directory(modelID: modelID, variantID: variantID)
        if !replacingCache, let cached = try? AssetManifest.read(from: dir), cached.version == AssetManifest.currentVersion {
            return cached
        }
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        var files: [AssetManifest.File] = []
        var fullModel: ModelDescription?
        for tier in AssetTier.allCases {
            guard let detail = tier.detail else { continue }
            guard let model = try make(detail) else { throw BakeError.noModel(modelID) }
            let url = dir.appendingPathComponent(tier.fileName)
            try USDZExporter.export(model, to: url)
            files.append(.init(tier: tier, fileName: tier.fileName, bytes: try Self.fileSize(url), triangles: model.triangleCount))
            if tier == .full { fullModel = model }
        }
        guard let fullModel, let bounds = fullModel.bounds else { throw BakeError.noModel(modelID) }

        let posterURL = dir.appendingPathComponent(AssetTier.poster.fileName)
        try USDZExporter.renderPoster(fullModel).write(to: posterURL, options: .atomic)
        files.insert(.init(tier: .poster, fileName: AssetTier.poster.fileName, bytes: try Self.fileSize(posterURL), triangles: nil), at: 0)

        let cm = bounds.size * 100
        let manifest = AssetManifest(
            modelID: modelID,
            variantID: variantID,
            measuredSize: Dimensions(width: Double(cm.x), height: Double(cm.y), depth: Double(cm.z)),
            files: files
        )
        try manifest.write(to: dir)
        return manifest
    }

    /// Takes in a finished USDZ (from Object Capture or an upload) as the full tier,
    /// renders its poster and measures it. There is no preview tier: iOS reconstructs at a
    /// single detail level, and decimating on device is future work.
    func ingest(modelID: String, variantID: String, usdzAt source: URL) async throws -> AssetManifest {
        let dir = directory(modelID: modelID, variantID: variantID)
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let fullURL = dir.appendingPathComponent(AssetTier.full.fileName)
        try FileManager.default.copyItem(at: source, to: fullURL)
        let posterURL = dir.appendingPathComponent(AssetTier.poster.fileName)
        try USDZExporter.renderPoster(usdzAt: fullURL).write(to: posterURL, options: .atomic)

        let size = try await Self.measure(fullURL).size * 100
        let manifest = AssetManifest(
            modelID: modelID,
            variantID: variantID,
            measuredSize: Dimensions(width: Double(size.x), height: Double(size.y), depth: Double(size.z)),
            files: [
                .init(tier: .poster, fileName: AssetTier.poster.fileName, bytes: try Self.fileSize(posterURL), triangles: nil),
                .init(tier: .full, fileName: AssetTier.full.fileName, bytes: try Self.fileSize(fullURL), triangles: try? USDZExporter.triangleCount(usdzAt: fullURL)),
            ]
        )
        try manifest.write(to: dir)
        return manifest
    }

    /// True-size bounds as RealityKit sees them, honouring the file's units. This is the
    /// same engine the viewer and AR use, so the measurement matches what shoppers get.
    @MainActor
    static func measure(_ url: URL) async throws -> Bounds {
        let entity = try await Entity(contentsOf: url)
        let box = entity.visualBounds(relativeTo: nil)
        return Bounds(min: box.min, max: box.max)
    }

    static func fileSize(_ url: URL) throws -> Int {
        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        return values.fileSize ?? 0
    }
}
