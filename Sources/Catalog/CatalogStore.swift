import Foundation
import Observation

/// Holds the catalog (bundled products plus what sellers have published) and the
/// shopper's current filters.
@Observable
final class CatalogStore {
    private let bundledProducts: [Product]
    /// Seller listings, newest first.
    private(set) var published: [Product]
    var selectedCategory: Category?
    var query = ""
    private(set) var loadError: String?

    /// Where published listings are saved. nil keeps them in memory only.
    private let listingsURL: URL?

    /// Newly published listings lead the catalog.
    var products: [Product] { published + bundledProducts }

    init(products: [Product], listingsURL: URL? = nil) {
        bundledProducts = products
        self.listingsURL = listingsURL
        published = listingsURL.flatMap { try? JSONDecoder().decode([Product].self, from: Data(contentsOf: $0)) } ?? []
    }

    static let defaultListingsURL = URL.applicationSupportDirectory.appendingPathComponent("listings.json")

    /// Store backed by the catalog JSON shipped in the app bundle and the seller's saved listings.
    static func bundled() -> CatalogStore {
        do {
            return CatalogStore(products: try CatalogLoader.load(), listingsURL: defaultListingsURL)
        } catch {
            let store = CatalogStore(products: [], listingsURL: defaultListingsURL)
            store.loadError = "Couldn't load the catalog."
            return store
        }
    }

    /// Adds a seller's listing to the catalog. Its size is what the pipeline measured,
    /// not what was typed, so the listing can't claim a size its model doesn't have.
    @discardableResult
    func publish(_ draft: ListingDraft, manifest: AssetManifest) throws -> Product {
        let measured = manifest.measuredSize
        let product = Product(
            id: manifest.modelID,
            name: draft.name.trimmingCharacters(in: .whitespaces),
            category: draft.category,
            subtitle: draft.subtitle,
            price: draft.price,
            dimensions: Dimensions(width: Self.tenth(measured.width), height: Self.tenth(measured.height), depth: Self.tenth(measured.depth)),
            variants: [Variant(id: manifest.variantID, name: draft.colorName, color: "#FFFFFF")],
            modelID: manifest.modelID
        )
        published.removeAll { $0.id == product.id }
        published.insert(product, at: 0)
        try save()
        return product
    }

    private func save() throws {
        guard let listingsURL else { return }
        try FileManager.default.createDirectory(at: listingsURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(published).write(to: listingsURL, options: .atomic)
    }

    private static func tenth(_ value: Double) -> Double { (value * 10).rounded() / 10 }

    /// Categories that have at least one product, in a stable order.
    var categories: [Category] {
        let present = Set(products.map(\.category))
        return Category.allCases.filter(present.contains)
    }

    /// Products matching the selected category and the search text.
    var visibleProducts: [Product] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return products.filter { product in
            if let selectedCategory, product.category != selectedCategory { return false }
            guard !needle.isEmpty else { return true }
            return [product.name, product.subtitle, product.category.title].contains {
                $0.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
    }

    func product(id: Product.ID) -> Product? {
        products.first { $0.id == id }
    }
}
