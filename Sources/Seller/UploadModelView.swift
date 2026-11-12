import SwiftUI
import UniformTypeIdentifiers

/// Bring a USDZ made elsewhere. It goes through the same measuring and budget checks.
struct UploadModelView: View {
    let draft: ListingDraft
    var onFinished: (AssetManifest) -> Void = { _ in }

    @State private var isImporting = false
    @State private var isWorking = false
    @State private var manifest: AssetManifest?
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Upload a USDZ")
                .font(Theme.Typography.title)
            Text("Export from your 3D tool in real-world units. Plinth measures the file, so shoppers see it at the size it really is.")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.inkSecondary)
            if let manifest {
                Label("Measured \(manifest.measuredSize.formatted)", systemImage: "checkmark.circle.fill")
                    .font(Theme.Typography.headline)
            }
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Theme.Palette.accent)
            }
            Spacer()
            Button {
                isImporting = true
            } label: {
                if isWorking { ProgressView().tint(.white) } else { Text("Choose file") }
            }
            .buttonStyle(.primary)
            .disabled(isWorking)
        }
        .padding(Theme.Spacing.xl)
        .background(Theme.Palette.ground)
        .navigationTitle("Upload a file")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.usdz]) { result in
            guard case .success(let url) = result else { return }
            Task { await ingest(url) }
        }
    }

    private func ingest(_ url: URL) async {
        isWorking = true
        defer { isWorking = false }
        errorMessage = nil
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let result = try await AssetBaker.shared.ingest(
                modelID: "listing-\(draft.id.uuidString.lowercased())", variantID: "default", usdzAt: url
            )
            manifest = result
            onFinished(result)
        } catch {
            errorMessage = "That file couldn't be read as a 3D model."
        }
    }
}
