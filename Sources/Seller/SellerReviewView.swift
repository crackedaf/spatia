import RealityKit
import SwiftUI

/// Last step for a seller: check the model, its measured size and what it will cost
/// shoppers to download, then publish.
struct SellerReviewView: View {
    let draft: ListingDraft
    let manifest: AssetManifest

    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @State private var model: Entity?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ZStack {
                    Theme.Palette.stage
                    ModelViewer(model: model)
                    if model == nil { ProgressView().tint(Theme.Palette.onStage) }
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 20))

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("True size").font(Theme.Typography.headline)
                    HStack(spacing: Theme.Spacing.s) {
                        StatCard(label: "Width", value: "\(Dimensions.format(manifest.measuredSize.width)) cm")
                        StatCard(label: "Height", value: "\(Dimensions.format(manifest.measuredSize.height)) cm")
                        StatCard(label: "Depth", value: "\(Dimensions.format(manifest.measuredSize.depth)) cm")
                    }
                    Text("Measured from the model. Shoppers see it at exactly this size in AR. If it's wrong, go back and fix the capture.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("Delivery files").font(Theme.Typography.headline)
                    BudgetTable(manifest: manifest)
                }

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.accent)
                }
            }
            .padding(Theme.Spacing.xl)
            .padding(.bottom, 80)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Publish to store", action: publish)
                .buttonStyle(.primary)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.s)
        }
        .background(Theme.Palette.ground)
        .foregroundStyle(Theme.Palette.ink)
        .navigationTitle("Model ready")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task { await loadModel() }
    }

    private func loadModel() async {
        let baker = AssetBaker.forModel(manifest.modelID)
        guard let file = manifest.file(for: .full) else { return }
        let url = await baker.directory(modelID: manifest.modelID, variantID: manifest.variantID).appendingPathComponent(file.fileName)
        model = try? await Entity(contentsOf: url)
    }

    private func publish() {
        do {
            let product = try catalog.publish(draft, manifest: manifest)
            router.open(.product(id: product.id))
        } catch {
            errorMessage = "Couldn't save the listing. Check free space and try again."
        }
    }
}

/// Budget against measured size for each delivery file.
struct BudgetTable: View {
    let manifest: AssetManifest

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
            GridRow {
                Text("File")
                Text("Budget")
                Text("Actual")
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Theme.Palette.inkSecondary)
            .padding(.vertical, 8)
            ForEach(BudgetLine.lines(for: manifest)) { line in
                Divider().gridCellUnsizedAxes(.horizontal)
                GridRow {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(line.tier.title).font(.system(size: 14, weight: .semibold))
                        Text(line.tier.formatDescription)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.Palette.inkSecondary)
                    }
                    Text("≤ \(ByteFormat.string(line.budget))")
                    actual(line)
                }
                .font(.system(size: 14))
                .padding(.vertical, 10)
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.Palette.hairline))
    }

    @ViewBuilder
    private func actual(_ line: BudgetLine) -> some View {
        switch line.isWithinBudget {
        case true?:
            Label(ByteFormat.string(line.actual ?? 0), systemImage: "checkmark")
                .labelStyle(.titleAndIcon)
        case false?:
            Label(ByteFormat.string(line.actual ?? 0), systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.Palette.accent)
                .accessibilityLabel("\(ByteFormat.string(line.actual ?? 0)), over budget")
        case nil:
            Text(line.tier == .preview ? "Not made on device" : "—")
                .font(.system(size: 12))
                .foregroundStyle(Theme.Palette.inkSecondary)
        }
    }
}
