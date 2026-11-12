import Foundation
import Observation
import RealityKit
import UIKit

/// Loads a product's asset tier by tier: the poster appears at once, the preview model
/// replaces it, and the full model replaces the preview. Never steps back down a tier,
/// and keeps the best tier it has if a later one fails.
@MainActor
@Observable
final class ProgressiveModelLoader {
    /// How long a tier took and how big it was, for the debug overlay.
    struct Timing: Equatable {
        let bytes: Int
        let seconds: TimeInterval
    }

    private(set) var manifest: AssetManifest?
    private(set) var poster: UIImage?
    private(set) var model: Entity?
    /// Highest tier shown so far.
    private(set) var loadedTier: AssetTier?
    private(set) var progress: [AssetTier: Double] = [:]
    /// Local files for the tiers fetched so far; AR Quick Look opens the full one.
    private(set) var fileURLs: [AssetTier: URL] = [:]
    private(set) var timings: [AssetTier: Timing] = [:]
    private(set) var errorMessage: String?

    /// AR needs the full model: it is the one measured against the catalog.
    var isARReady: Bool { loadedTier == .full }

    private let source: AssetSource
    private let decode: @MainActor (URL) async throws -> Entity

    init(
        source: AssetSource,
        decode: @escaping @MainActor (URL) async throws -> Entity = { try await Entity(contentsOf: $0) }
    ) {
        self.source = source
        self.decode = decode
    }

    func load(product: Product, variant: Variant) async {
        reset()
        do {
            manifest = try await source.manifest(for: product, variant: variant)
        } catch {
            errorMessage = "Couldn't load the 3D model."
            return
        }
        guard let manifest else { return }

        // Captured and uploaded models may not have every tier; climb through what exists.
        for tier in AssetTier.allCases where manifest.file(for: tier) != nil {
            let started = Date()
            do {
                let url = try await source.fetch(tier, of: manifest) { [weak self] value in
                    Task { @MainActor in self?.progress[tier] = value }
                }
                try Task.checkCancellation()
                fileURLs[tier] = url
                if tier == .poster {
                    poster = UIImage(contentsOfFile: url.path)
                } else {
                    apply(try await decode(url), tier: tier)
                }
                progress[tier] = 1
                timings[tier] = Timing(bytes: manifest.file(for: tier)?.bytes ?? 0, seconds: Date().timeIntervalSince(started))
            } catch is CancellationError {
                return
            } catch {
                // A missing poster is cosmetic; a failed model tier stops the climb but keeps what we have.
                guard tier != .poster else { continue }
                errorMessage = loadedTier == nil ? "Couldn't load the 3D model." : "Showing a lighter model."
                return
            }
        }
    }

    /// Shows `entity` if it is a higher tier than what is on screen.
    func apply(_ entity: Entity, tier: AssetTier) {
        if let loadedTier, tier <= loadedTier { return }
        model = entity
        loadedTier = tier
    }

    private func reset() {
        manifest = nil
        poster = nil
        model = nil
        loadedTier = nil
        progress = [:]
        fileURLs = [:]
        timings = [:]
        errorMessage = nil
    }
}
