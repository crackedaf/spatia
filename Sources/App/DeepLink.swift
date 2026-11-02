import Foundation

/// Links into the app, e.g. `plinth://product/lamp-dome` from a shared product.
enum DeepLink: Equatable {
    case product(id: String)
    case sell

    static let scheme = "plinth"

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        let parts = [url.host()].compactMap { $0 } + url.pathComponents.filter { $0 != "/" }
        switch (parts.first?.lowercased(), parts.dropFirst().first) {
        case ("product", let id?) where !id.isEmpty: self = .product(id: id)
        case ("sell", _): self = .sell
        default: return nil
        }
    }

    var url: URL {
        switch self {
        case .product(let id): URL(string: "\(Self.scheme)://product/\(id)")!
        case .sell: URL(string: "\(Self.scheme)://sell")!
        }
    }
}
