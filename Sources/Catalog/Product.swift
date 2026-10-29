import Foundation

/// A product in the store. Dimensions are the real-world size in centimetres;
/// the 3D model and AR placement are held to these numbers.
struct Product: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: Category
    let subtitle: String
    /// Price in rupees. Whole rupees only for the demo store.
    let price: Int
    let dimensions: Dimensions
    let variants: [Variant]
    /// Identifier of the 3D asset, or nil when the product has no model yet.
    let modelID: String?

    var has3DModel: Bool { modelID != nil }
    var defaultVariant: Variant? { variants.first }
}

enum Category: String, Codable, CaseIterable, Identifiable {
    case lamps, chairs, bags, decor, kitchen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lamps: "Lamps"
        case .chairs: "Chairs"
        case .bags: "Bags"
        case .decor: "Decor"
        case .kitchen: "Kitchen"
        }
    }
}

/// Bounding-box size in centimetres: width (x), height (y), depth (z).
struct Dimensions: Codable, Hashable {
    let width: Double
    let height: Double
    let depth: Double

    /// Size in metres, the unit RealityKit and USD scenes use.
    var meters: SIMD3<Float> {
        SIMD3(Float(width / 100), Float(height / 100), Float(depth / 100))
    }

    /// "32 × 48 × 32 cm"
    var formatted: String {
        "\(Self.format(width)) × \(Self.format(height)) × \(Self.format(depth)) cm"
    }

    /// Formats centimetres without a trailing ".0" ("32", "12.5").
    static func format(_ cm: Double) -> String {
        let rounded = (cm * 10).rounded() / 10
        return rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
    }
}

struct Variant: Codable, Hashable, Identifiable {
    let id: String
    let name: String
    /// Main material color as "#RRGGBB".
    let color: String
}

extension Product {
    static let priceStyle = IntegerFormatStyle<Int>.Currency(code: "INR")
        .locale(Locale(identifier: "en_IN"))
        .precision(.fractionLength(0))

    /// "₹3,499"
    var formattedPrice: String { price.formatted(Self.priceStyle) }
}

extension UInt32 {
    /// Parses "#RRGGBB" or "RRGGBB". Returns nil for anything else.
    init?(hexString: String) {
        let digits = hexString.hasPrefix("#") ? String(hexString.dropFirst()) : hexString
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self = value
    }
}
