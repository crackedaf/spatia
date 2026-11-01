import Foundation

/// The files a product's 3D asset is delivered as, in the order a viewer fetches them.
enum AssetTier: String, CaseIterable, Codable, Comparable {
    /// Rendered image shown the instant a product opens.
    case poster
    /// Low-detail model the shopper can rotate while the full one streams.
    case preview
    /// Full-detail model, also used for AR.
    case full

    var fileName: String {
        switch self {
        case .poster: "poster.png"
        case .preview: "preview.usdz"
        case .full: "full.usdz"
        }
    }

    var title: String {
        switch self {
        case .poster: "Poster"
        case .preview: "Preview"
        case .full: "Full"
        }
    }

    var formatDescription: String {
        switch self {
        case .poster: "PNG, shown first"
        case .preview: "USDZ, low detail"
        case .full: "USDZ, AR ready"
        }
    }

    /// Size budget in bytes. These are targets; the manifest records what was actually produced.
    var budgetBytes: Int {
        switch self {
        case .poster: 60_000
        case .preview: 150_000
        case .full: 1_500_000
        }
    }

    /// Geometry detail used to build this tier, or nil for the poster image.
    var detail: LevelOfDetail? {
        switch self {
        case .poster: nil
        case .preview: .preview
        case .full: .full
        }
    }

    static func < (lhs: AssetTier, rhs: AssetTier) -> Bool {
        allCases.firstIndex(of: lhs)! < allCases.firstIndex(of: rhs)!
    }
}

/// Formats byte counts the way the debug overlay and seller screens show them ("148 KB").
enum ByteFormat {
    static func string(_ bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}
