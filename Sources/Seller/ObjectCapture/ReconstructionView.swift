import SwiftUI

/// Shows reconstruction progress, then ingests the model into the asset pipeline.
struct ReconstructionView: View {
    let draft: ListingDraft
    let images: URL
    var onFinished: (AssetManifest) -> Void = { _ in }

    @State private var progress = 0.0
    @State private var phase = Phase.reconstructing

    enum Phase: Equatable {
        case reconstructing, preparing, done(AssetManifest), failed(String)
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            switch phase {
            case .reconstructing:
                ProgressView(value: progress) {
                    Text("Building your 3D model")
                        .font(Theme.Typography.title)
                } currentValueLabel: {
                    Text("\(Int(progress * 100))% · keep the app open")
                }
            case .preparing:
                ProgressView("Measuring and preparing for streaming…")
            case .done(let manifest):
                Label("Model ready · \(manifest.measuredSize.formatted)", systemImage: "checkmark.circle.fill")
                    .font(Theme.Typography.headline)
                NavigationLink("Review & publish") {
                    SellerReviewView(draft: draft, manifest: manifest)
                }
                .buttonStyle(.primary)
            case .failed(let message):
                ContentUnavailableView("Couldn't build the model", systemImage: "exclamationmark.triangle", description: Text(message))
            }
            Spacer()
        }
        .padding(Theme.Spacing.xl)
        .background(Theme.Palette.ground)
        .navigationTitle("Processing")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(phase == .reconstructing || phase == .preparing)
        .task { await run() }
    }

    private func run() async {
        let output = CaptureStorage.directory(for: draft).appendingPathComponent("model.usdz")
        do {
            try await ReconstructionService.reconstruct(images: images, to: output) { value in
                Task { @MainActor in progress = value }
            }
            phase = .preparing
            let manifest = try await AssetBaker.listings.ingest(
                modelID: AssetBaker.listingModelID(for: draft), variantID: "default", usdzAt: output
            )
            phase = .done(manifest)
            onFinished(manifest)
        } catch ReconstructionService.Failure.unsupported {
            phase = .failed("This device can't reconstruct models. Use Shape + photos instead.")
        } catch {
            phase = .failed("Something went wrong while building the model. Try capturing again in steady light.")
        }
    }
}

/// Runs capture, then reconstruction, as one step of the seller flow.
struct ObjectCaptureCoordinator: View {
    let draft: ListingDraft
    var onFinished: (AssetManifest) -> Void = { _ in }

    @State private var images: URL?

    var body: some View {
        if let images {
            ReconstructionView(draft: draft, images: images, onFinished: onFinished)
        } else {
            ObjectCaptureFlowView(draft: draft) { images = $0 }
        }
    }
}
