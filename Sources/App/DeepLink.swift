import Foundation

/// Links into the app, e.g. `plinth://product/lamp-dome` from a shared product.
enum DeepLink: Equatable {
    case product(id: String)
    /// Opens the product and goes straight into AR once its full model is ready.
    case productInAR(id: String)
    case sell

    static let scheme = "plinth"

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        let parts = [url.host()].compactMap { $0 } + url.pathComponents.filter { $0 != "/" }
        let rest = Array(parts.dropFirst())
        switch (parts.first?.lowercased(), rest.first) {
        case ("product", let id?) where !id.isEmpty:
            self = rest.dropFirst().first?.lowercased() == "ar" ? .productInAR(id: id) : .product(id: id)
        case ("sell", _): self = .sell
        default: return nil
        }
    }

    var url: URL {
        switch self {
        case .product(let id): URL(string: "\(Self.scheme)://product/\(id)")!
        case .productInAR(let id): URL(string: "\(Self.scheme)://product/\(id)/ar")!
        case .sell: URL(string: "\(Self.scheme)://sell")!
        }
    }
}
