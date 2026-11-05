import Foundation

/// Where a viewer gets a product's asset files. The local source reads baked files;
/// a CDN-backed source would download them. Either way the viewer sees file URLs.
protocol AssetSource: Sendable {
    func manifest(for product: Product, variant: Variant) async throws -> AssetManifest
    /// Returns a local file URL for `tier`, reporting transfer progress from 0 to 1.
    func fetch(_ tier: AssetTier, of manifest: AssetManifest, progress: @escaping @Sendable (Double) -> Void) async throws -> URL
}

enum AssetSourceError: Error, Equatable {
    case missingTier(AssetTier)
}

/// Network conditions to simulate when serving local files, so streaming behaviour
/// can be seen and tested without a server. `instant` is the default.
enum NetworkProfile: String, CaseIterable, Codable, Identifiable {
    case instant
    case fast4G
    case slow3G

    var id: String { rawValue }

    var title: String {
        switch self {
        case .instant: "No delay"
        case .fast4G: "Fast 4G"
        case .slow3G: "Slow 3G"
        }
    }

    /// Round-trip latency in seconds.
    var latency: TimeInterval {
        switch self {
        case .instant: 0
        case .fast4G: 0.08
        case .slow3G: 0.4
        }
    }

    /// Throughput in bytes per second, or nil for unlimited.
    var bytesPerSecond: Double? {
        switch self {
        case .instant: nil
        case .fast4G: 2_500_000
        case .slow3G: 50_000
        }
    }

    func transferTime(bytes: Int) -> TimeInterval {
        guard let bytesPerSecond else { return latency }
        return latency + Double(bytes) / bytesPerSecond
    }

    static let defaultsKey = "networkProfile"

    /// The profile chosen in the debug overlay, or `-networkProfile slow3G` at launch.
    static var current: NetworkProfile {
        get { UserDefaults.standard.string(forKey: defaultsKey).flatMap(NetworkProfile.init(rawValue:)) ?? .instant }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey) }
    }
}

/// Serves files the `AssetBaker` produced, optionally throttled by a `NetworkProfile`.
struct LocalAssetSource: AssetSource {
    let baker: AssetBaker
    var network: @Sendable () -> NetworkProfile = { NetworkProfile.current }

    func manifest(for product: Product, variant: Variant) async throws -> AssetManifest {
        try await baker.bake(product: product, variant: variant)
    }

    func fetch(_ tier: AssetTier, of manifest: AssetManifest, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        guard let file = manifest.file(for: tier) else { throw AssetSourceError.missingTier(tier) }
        let url = await baker.directory(modelID: manifest.modelID, variantID: manifest.variantID)
            .appendingPathComponent(file.fileName)
        let duration = network().transferTime(bytes: file.bytes)
        if duration > 0 {
            let steps = 10
            for step in 1...steps {
                try await Task.sleep(for: .seconds(duration / Double(steps)))
                progress(Double(step) / Double(steps))
            }
        } else {
            progress(1)
        }
        return url
    }
}
