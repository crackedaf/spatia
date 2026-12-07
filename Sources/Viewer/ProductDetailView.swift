import RealityKit
import SwiftUI

/// Product page: an interactive 3D stage on top, details and actions in a sheet below.
struct ProductDetailView: View {
    let product: Product
    /// Jump into AR as soon as the full model has loaded (from an AR deep link).
    var opensARWhenReady = false

    @State private var variant: Variant?
    @State private var loader = ProgressiveModelLoader(source: LocalAssetSource.library)
    @State private var showsDimensions = true
    @State private var showsAR = false
    // Read through `bool(forKey:)` so `-showsAssetDebug YES` at launch works too.
    @State private var showsAssetDebug = UserDefaults.standard.bool(forKey: UserDefaults.showsAssetDebugKey)

    private var selectedVariant: Variant? { variant ?? product.defaultVariant }

    var body: some View {
        GeometryReader { proxy in
            let stageHeight = proxy.size.height * 0.56
            ZStack(alignment: .top) {
                Theme.Palette.ground.ignoresSafeArea()
                stage(topInset: proxy.safeAreaInsets.top)
                    .frame(height: stageHeight + proxy.safeAreaInsets.top)
                    .ignoresSafeArea(edges: .top)
                    .onTapGesture(count: 3) {
                        showsAssetDebug.toggle()
                        UserDefaults.standard.set(showsAssetDebug, forKey: UserDefaults.showsAssetDebugKey)
                    }
                details
                    .padding(.top, stageHeight - Theme.Radius.sheet)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsDimensions.toggle()
                } label: {
                    Label(showsDimensions ? "Hide size" : "Show size", systemImage: "ruler")
                        .labelStyle(.titleAndIcon)
                }
                .accessibilityValue(showsDimensions ? "Showing dimensions" : "Hidden")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {} label: { Image(systemName: "heart") }
                    .accessibilityLabel("Save")
            }
        }
        // The bar takes the stage color so the stage reads as one dark surface up to the status bar.
        .toolbarBackground(Theme.Palette.stage, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task(id: selectedVariant?.id) { await load() }
        .fullScreenCover(isPresented: $showsAR) {
            if let model = loader.model, loader.isARReady {
                ARPlacementView(product: product, model: model, modelURL: loader.fileURLs[.full])
            }
        }
    }

    // MARK: - Stage

    /// - Parameter topInset: the stage runs under the navigation bar; overlays start below it.
    private func stage(topInset: CGFloat) -> some View {
        ZStack {
            Theme.Palette.stage
            // A RealityView left alive under the AR cover stops the AR view from drawing the
            // camera feed: the room renders black behind the product. So the viewer leaves
            // while AR is open and the poster holds its place.
            if !showsAR {
                ModelViewer(model: loader.model, showsDimensions: showsDimensions && loader.loadedTier == .full)
            }
            if loader.model == nil || showsAR {
                if let poster = loader.poster {
                    // The poster is a render of the full model, so it holds the stage until a model arrives.
                    Image(uiImage: poster)
                        .resizable()
                        .scaledToFit()
                        .padding(48)
                        .accessibilityLabel("Picture of \(product.name)")
                } else if let message = loader.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.onStageSecondary)
                } else {
                    ProgressView()
                        .tint(Theme.Palette.onStage)
                        .accessibilityLabel("Loading 3D model")
                }
            }
            VStack {
                if showsAssetDebug {
                    AssetDebugOverlay(manifest: loader.manifest, timings: loader.timings, progress: loader.progress)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Theme.Spacing.l)
                        .padding(.top, topInset + Theme.Spacing.s)
                }
                Spacer()
                stageFooter
                    .padding(.bottom, Theme.Radius.sheet + Theme.Spacing.l)
            }
        }
    }

    @ViewBuilder
    private var stageFooter: some View {
        if loader.manifest != nil, !loader.isARReady, loader.errorMessage == nil {
            VStack(spacing: Theme.Spacing.s) {
                Text("Sharpening details · \(fullPercent)%")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.onStage)
                ProgressView(value: loader.progress[.full] ?? 0)
                    .tint(Theme.Palette.onStage)
                    .frame(width: 220)
            }
            .accessibilityElement(children: .combine)
        } else {
            Label("Drag to rotate · Pinch to zoom", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.onStage)
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background(Capsule().fill(Theme.Palette.stageRaised))
                .accessibilityHidden(true)
        }
    }

    private var fullPercent: Int { Int(((loader.progress[.full] ?? 0) * 100).rounded()) }

    // MARK: - Details sheet

    private var details: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(product.name)
                            .font(Theme.Typography.title)
                        Spacer()
                        Text(product.formattedPrice)
                            .font(.system(size: 20, weight: .semibold))
                    }
                    Text(product.subtitle)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }
                if product.variants.count > 1 {
                    variantPicker
                }
                HStack(spacing: Theme.Spacing.s) {
                    StatCard(label: "Width", value: "\(Dimensions.format(product.dimensions.width)) cm")
                    StatCard(label: "Height", value: "\(Dimensions.format(product.dimensions.height)) cm")
                    StatCard(label: "Depth", value: "\(Dimensions.format(product.dimensions.depth)) cm")
                }
                VStack(spacing: 10) {
                    Button { showsAR = true } label: {
                        Label(loader.isARReady ? "View in your space" : "Preparing AR · \(fullPercent)%", systemImage: "arkit")
                    }
                    .buttonStyle(PrimaryButtonStyle(
                        background: loader.isARReady ? Theme.Palette.ink : Color(hex: 0xD9D5CC),
                        foreground: loader.isARReady ? .white : Color(hex: 0x4A4843)
                    ))
                    .disabled(!loader.isARReady)
                    Button("Add to cart") {}
                        .buttonStyle(.secondary)
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.top, 22)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.sheet, topTrailingRadius: Theme.Radius.sheet)
                .fill(Theme.Palette.ground)
                .ignoresSafeArea(edges: .bottom)
        )
        .foregroundStyle(Theme.Palette.ink)
    }

    private var variantPicker: some View {
        HStack {
            (Text("Color · ").foregroundStyle(Theme.Palette.inkSecondary)
                + Text(selectedVariant?.name ?? "").fontWeight(.semibold))
                .font(.system(size: 14))
            Spacer()
            HStack(spacing: Theme.Spacing.m) {
                ForEach(product.variants) { option in
                    SwatchButton(variant: option, isSelected: option.id == selectedVariant?.id) {
                        variant = option
                    }
                }
            }
        }
    }

    // MARK: - Loading

    private func load() async {
        guard let selectedVariant else { return }
        await loader.load(product: product, variant: selectedVariant)
        if opensARWhenReady, loader.isARReady, !showsAR {
            // Let the navigation push finish; a cover presented mid-transition is dropped.
            try? await Task.sleep(for: .milliseconds(600))
            showsAR = true
        }
    }
}

/// Round color swatch with a ring when selected.
struct SwatchButton: View {
    let variant: Variant
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Color(hex: UInt32(hexString: variant.color) ?? 0))
                .frame(width: 32, height: 32)
                .padding(5)
                .overlay(Circle().strokeBorder(isSelected ? Theme.Palette.ink : .clear, lineWidth: 2))
                .frame(width: Theme.minTapTarget, height: Theme.minTapTarget)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(variant.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
