import SwiftUI

/// Engineering overlay for the 3D stage: what each tier weighs, how long it took and
/// whether it fits its budget. Every number here is measured, never estimated.
struct AssetDebugOverlay: View {
    let manifest: AssetManifest?
    let timings: [AssetTier: ProgressiveModelLoader.Timing]
    let progress: [AssetTier: Double]

    @AppStorage(NetworkProfile.defaultsKey) private var network = NetworkProfile.instant.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text("DEBUG")
                Menu {
                    Picker("Network", selection: $network) {
                        ForEach(NetworkProfile.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                } label: {
                    Text("· \(NetworkProfile(rawValue: network)?.title ?? network) ▾")
                }
                .accessibilityLabel("Simulated network")
            }
            ForEach(BudgetLine.lines(for: manifest)) { line in
                Text(row(for: line))
                    .foregroundStyle(line.isWithinBudget == false ? Color(hex: 0xFCA5A5) : Theme.Palette.onStageSecondary)
            }
            if let manifest {
                Text("measured \(manifest.measuredSize.formatted)")
            }
        }
        .font(Theme.Typography.mono)
        .foregroundStyle(Theme.Palette.onStageSecondary)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Theme.Palette.stage.opacity(0.7), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color(hex: 0x6B6B73), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
        )
    }

    /// "full     82.7 KB ≤1.5 MB  2432 △  0.31 s"
    private func row(for line: BudgetLine) -> String {
        let name = line.tier.rawValue.padding(toLength: 8, withPad: " ", startingAt: 0)
        guard let actual = line.actual else { return "\(name) —" }
        var parts = ["\(name) \(ByteFormat.string(actual)) ≤\(ByteFormat.string(line.budget))"]
        if let triangles = manifest?.file(for: line.tier)?.triangles {
            parts.append("\(triangles) △")
        }
        if let timing = timings[line.tier] {
            parts.append(String(format: "%.2f s", timing.seconds))
        } else if let p = progress[line.tier], p < 1 {
            parts.append("\(Int(p * 100))%")
        }
        return parts.joined(separator: "  ")
    }
}

extension UserDefaults {
    /// Debug overlay on the 3D stage. Toggle with a triple tap on the stage,
    /// or launch with `-showsAssetDebug YES`.
    static let showsAssetDebugKey = "showsAssetDebug"
}
