import UIKit

/// Rendered posters for catalog cards, kept in memory once loaded.
/// Posters come from the same baked assets the viewer streams, so the grid and the
/// product page always show the same object.
actor PosterCache {
    static let shared = PosterCache(bakerFor: { AssetBaker.forModel($0) })

    private let bakerFor: @Sendable (String) -> AssetBaker
    private var images: [String: UIImage] = [:]

    init(bakerFor: @escaping @Sendable (String) -> AssetBaker) {
        self.bakerFor = bakerFor
    }

    func poster(for product: Product) async -> UIImage? {
        guard let variant = product.defaultVariant, let modelID = product.modelID else { return nil }
        let baker = bakerFor(modelID)
        let key = "\(product.id)/\(variant.id)"
        if let cached = images[key] { return cached }
        guard let manifest = try? await baker.bake(product: product, variant: variant),
              let file = manifest.file(for: .poster)
        else { return nil }
        let url = await baker.directory(modelID: manifest.modelID, variantID: variant.id).appendingPathComponent(file.fileName)
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        images[key] = image
        return image
    }
}
