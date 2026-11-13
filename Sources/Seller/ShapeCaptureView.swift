import PhotosUI
import RealityKit
import SwiftUI

/// Shape + photos: the seller picks a shape, types its size and adds a photo per side.
/// A live 3D preview updates as they go; "Build" runs the same pipeline as catalog products.
struct ShapeCaptureView: View {
    let draft: ListingDraft
    var onBuilt: (AssetManifest) -> Void = { _ in }

    @State private var spec = ShapeSpec()
    @State private var photos: [PhotoSlot: Data] = [:]
    @State private var preview: Entity?
    @State private var isBuilding = false
    @State private var builtManifest: AssetManifest?
    @State private var errorMessage: String?
    @State private var cameraSlot: PhotoSlot?
    @State private var showsReview = false

    private let hasCamera = UIImagePickerController.isSourceTypeAvailable(.camera)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                ZStack {
                    Theme.Palette.stage
                    ModelViewer(model: preview, showsDimensions: true)
                    if preview == nil { ProgressView().tint(Theme.Palette.onStage) }
                }
                .frame(height: 260)
                .clipShape(RoundedRectangle(cornerRadius: 20))

                Picker("Shape", selection: $spec.kind) {
                    ForEach(ShapeSpec.Kind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                sizeFields
                photoSlots

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.accent)
                }
                if let builtManifest {
                    BuiltSummary(manifest: builtManifest)
                }
            }
            .padding(Theme.Spacing.xl)
            .padding(.bottom, 80)
        }
        .safeAreaInset(edge: .bottom) {
            Group {
                if builtManifest != nil {
                    Button("Review & publish") { showsReview = true }
                } else {
                    Button {
                        Task { await build() }
                    } label: {
                        if isBuilding { ProgressView().tint(.white) } else { Text("Build 3D model") }
                    }
                    .disabled(!canBuild || isBuilding)
                }
            }
            .buttonStyle(.primary)
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.s)
        }
        .background(Theme.Palette.ground)
        .foregroundStyle(Theme.Palette.ink)
        .toolbar(.hidden, for: .tabBar)
        .navigationTitle("Shape + photos")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: PreviewKey(spec: spec, photoCount: photos.count, photoBytes: photos.values.reduce(0) { $0 + $1.count })) {
            builtManifest = nil
            await refreshPreview()
        }
        .navigationDestination(isPresented: $showsReview) {
            if let builtManifest {
                SellerReviewView(draft: draft, manifest: builtManifest)
            }
        }
        #if DEBUG
        .task {
            guard let demo = SellerDemo.requested, ["shape", "review"].contains(demo), photos.isEmpty else { return }
            spec = ShapeSpec(kind: .box, width: 10, height: 14, depth: 10)
            photos = SellerDemo.photos(for: spec)
            if demo == "review" {
                await build()
                showsReview = builtManifest != nil
            }
        }
        #endif
        .sheet(item: $cameraSlot) { slot in
            CameraPicker { data in photos[slot] = data }
                .ignoresSafeArea()
        }
    }

    private var canBuild: Bool {
        spec.isValid && spec.slots.filter(\.isRequired).allSatisfy { photos[$0] != nil }
    }

    // MARK: - Inputs

    private var sizeFields: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Size in centimetres").font(Theme.Typography.headline)
            HStack(spacing: Theme.Spacing.s) {
                SizeField(label: spec.kind == .cylinder ? "Diameter" : "Width", value: $spec.width)
                SizeField(label: "Height", value: $spec.height)
                if spec.kind == .box {
                    SizeField(label: "Depth", value: $spec.depth)
                }
            }
            Text("Measure the real product. Shoppers will see it at exactly this size in AR.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.inkSecondary)
        }
    }

    private var photoSlots: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Photos").font(Theme.Typography.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.s) {
                ForEach(spec.slots) { slot in
                    PhotoSlotButton(slot: slot, data: photos[slot], hasCamera: hasCamera) { data in
                        photos[slot] = data
                    } takePhoto: {
                        cameraSlot = slot
                    }
                }
            }
            Text("Shoot each side straight on in even light. Sides you skip take the product's average color.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.inkSecondary)
        }
    }

    // MARK: - Building

    /// Photos for the slots this shape uses, sized for `detail`, plus the fill color.
    private func textures(for detail: LevelOfDetail) -> (photos: [PhotoSlot: Data], fill: UInt32?) {
        let used = spec.slots.compactMap { slot in photos[slot].map { (slot, $0) } }
        let sized = Dictionary(uniqueKeysWithValues: used.compactMap { slot, data in
            TextureProcessor.texture(from: data, maxPixels: TextureProcessor.maxPixels(for: detail)).map { (slot, $0) }
        })
        let fill = used.first.flatMap { TextureProcessor.averageColor(of: $0.1) }
        return (sized, fill)
    }

    private func refreshPreview() async {
        guard spec.isValid else { return }
        try? await Task.sleep(for: .milliseconds(250)) // debounce typing
        guard !Task.isCancelled else { return }
        let (sized, fill) = textures(for: .preview)
        let model = ShapeModelBuilder.make(spec, photos: sized, fillColor: fill, detail: .preview)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("shape-preview-\(UUID().uuidString).usdz")
        do {
            try USDZExporter.export(model, to: url)
            preview = try await Entity(contentsOf: url)
        } catch {
            errorMessage = "Couldn't update the preview."
        }
        try? FileManager.default.removeItem(at: url)
    }

    private func build() async {
        isBuilding = true
        defer { isBuilding = false }
        errorMessage = nil
        let preview = textures(for: .preview), full = textures(for: .full)
        let spec = spec
        do {
            let manifest = try await AssetBaker.listings.bake(
                modelID: AssetBaker.listingModelID(for: draft), variantID: "default", replacingCache: true
            ) { detail in
                let (photos, fill) = detail == .full ? full : preview
                return ShapeModelBuilder.make(spec, photos: photos, fillColor: fill, detail: detail)
            }
            builtManifest = manifest
            onBuilt(manifest)
        } catch {
            errorMessage = "Couldn't build the model. Try again."
        }
    }

    private struct PreviewKey: Equatable {
        let spec: ShapeSpec
        let photoCount: Int
        let photoBytes: Int
    }
}

private struct SizeField: View {
    let label: String
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Theme.Palette.inkSecondary)
            TextField(label, value: $value, format: .number.precision(.fractionLength(0...1)))
                .keyboardType(.decimalPad)
                .font(.system(size: 17, weight: .semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.small).strokeBorder(Theme.Palette.hairline))
    }
}

/// A square slot showing the photo for one side, or what's missing.
private struct PhotoSlotButton: View {
    let slot: PhotoSlot
    let data: Data?
    let hasCamera: Bool
    let picked: (Data) -> Void
    let takePhoto: () -> Void

    @State private var item: PhotosPickerItem?

    var body: some View {
        Menu {
            if hasCamera {
                Button("Take photo", systemImage: "camera", action: takePhoto)
            }
            PhotosPicker(selection: $item, matching: .images) {
                Label("Choose from library", systemImage: "photo.on.rectangle")
            }
        } label: {
            VStack(spacing: 6) {
                Theme.Palette.surface
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        if let data, let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Image(systemName: "plus")
                                .foregroundStyle(Theme.Palette.inkSecondary)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.small)
                        .strokeBorder(slot.isRequired && data == nil ? Theme.Palette.ink : Theme.Palette.hairline,
                                      style: StrokeStyle(lineWidth: 1, dash: data == nil ? [4, 3] : []))
                )
                Text(slot.title + (slot.isRequired ? " *" : ""))
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.title) photo")
        .accessibilityValue(data == nil ? (slot.isRequired ? "Required, missing" : "Missing") : "Added")
        .onChange(of: item) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) { picked(data) }
            }
        }
    }
}

/// Measured sizes of what was just built.
private struct BuiltSummary: View {
    let manifest: AssetManifest

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Model built", systemImage: "checkmark.circle.fill")
                .font(Theme.Typography.headline)
            Text("Measured \(manifest.measuredSize.formatted)")
            ForEach(manifest.files, id: \.tier) { file in
                Text("\(file.tier.title): \(ByteFormat.string(file.bytes))")
                    .foregroundStyle(Theme.Palette.inkSecondary)
            }
        }
        .font(Theme.Typography.caption)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.l)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
    }
}

/// System camera for devices that have one.
struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.9) {
                parent.onCapture(data)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
