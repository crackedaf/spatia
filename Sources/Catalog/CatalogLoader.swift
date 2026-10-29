import Foundation

/// Loads the product catalog from a JSON file in the app bundle.
enum CatalogLoader {
    enum LoadError: Error, Equatable {
        case missingResource(String)
    }

    struct Catalog: Codable {
        let version: Int
        let products: [Product]
    }

    static func load(named name: String = "catalog", in bundle: Bundle = .main) throws -> [Product] {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw LoadError.missingResource("\(name).json")
        }
        return try decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> [Product] {
        try JSONDecoder().decode(Catalog.self, from: data).products
    }
}

/// Anchor class so tests can find the app bundle with `Bundle(for:)`.
final class AppBundleToken {}
