import Foundation
import Observation

/// Holds the catalog and the shopper's current filters.
@Observable
final class CatalogStore {
    private(set) var products: [Product]
    var selectedCategory: Category?
    var query = ""
    private(set) var loadError: String?

    init(products: [Product]) {
        self.products = products
    }

    /// Store backed by the catalog JSON shipped in the app bundle.
    static func bundled() -> CatalogStore {
        do {
            return CatalogStore(products: try CatalogLoader.load())
        } catch {
            let store = CatalogStore(products: [])
            store.loadError = "Couldn't load the catalog."
            return store
        }
    }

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
