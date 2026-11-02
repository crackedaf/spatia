import RealityKit
import SwiftUI

/// Product page: a 3D stage on top, product details below.
struct ProductDetailView: View {
    let product: Product

    @State private var model: Entity?
    @State private var loadError: String?

    var body: some View {
        ZStack {
            Theme.Palette.stage.ignoresSafeArea()
            ModelViewer(model: model)
            if model == nil {
                if let loadError {
                    Text(loadError)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.onStageSecondary)
                } else {
                    ProgressView().tint(Theme.Palette.onStage)
                }
            }
        }
        .navigationTitle(product.name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: product.id) { await load() }
    }

    private func load() async {
        guard let variant = product.defaultVariant else { return }
        do {
            let manifest = try await AssetBaker.shared.bake(product: product, variant: variant)
            let dir = await AssetBaker.shared.directory(modelID: manifest.modelID, variantID: variant.id)
            guard let file = manifest.file(for: .full) else { return }
            model = try await Entity(contentsOf: dir.appendingPathComponent(file.fileName))
        } catch {
            loadError = "Couldn't load the 3D model."
        }
    }
}
