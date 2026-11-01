import Foundation

/// What was produced for one product variant. Written next to the files as manifest.json.
struct AssetManifest: Codable, Equatable {
    static let currentVersion = 1
    static let fileName = "manifest.json"

    struct File: Codable, Equatable {
        let tier: AssetTier
        let fileName: String
        /// Measured size on disk.
        let bytes: Int
        /// Triangle count for model tiers.
        let triangles: Int?
    }

    var version = AssetManifest.currentVersion
    let modelID: String
    let variantID: String
    /// Size measured from the full model's bounds, in centimetres.
    let measuredSize: Dimensions
    let files: [File]

    func file(for tier: AssetTier) -> File? {
        files.first { $0.tier == tier }
    }

    static func read(from directory: URL) throws -> AssetManifest {
        try JSONDecoder().decode(AssetManifest.self, from: Data(contentsOf: directory.appendingPathComponent(fileName)))
    }

    func write(to directory: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: directory.appendingPathComponent(Self.fileName), options: .atomic)
    }
}

/// Compares what a manifest measured against each tier's budget.
struct BudgetLine: Equatable, Identifiable {
    let tier: AssetTier
    let budget: Int
    /// Measured bytes, or nil before the tier has been produced.
    let actual: Int?

    var id: AssetTier { tier }

    /// nil until there is a measurement to judge.
    var isWithinBudget: Bool? { actual.map { $0 <= budget } }

    static func lines(for manifest: AssetManifest?) -> [BudgetLine] {
        AssetTier.allCases.map { tier in
            BudgetLine(tier: tier, budget: tier.budgetBytes, actual: manifest?.file(for: tier)?.bytes)
        }
    }
}
