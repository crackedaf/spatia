import ARKit
import RealityKit
import SwiftUI

/// Places a product on a real horizontal surface at its true size.
struct ARPlacementView: View {
    let product: Product
    /// Full-detail model at true size. The view places a copy, leaving the original untouched.
    let model: Entity

    @Environment(\.dismiss) private var dismiss
    @State private var state = ARPlacementState()
    @State private var isPlaced = false
    @State private var showsDimensions = true
    @State private var pinchStart: Float?
    @State private var dragStartYaw: Float?
    @State private var subscriptions = SubscriptionBag()

    static var isSupported: Bool { ARWorldTrackingConfiguration.isSupported }

    var body: some View {
        if Self.isSupported {
            placement
        } else {
            ContentUnavailableView(
                "AR isn't available",
                systemImage: "arkit",
                description: Text("Placing products at true size needs an iPhone or iPad with a rear camera.")
            )
            .overlay(alignment: .topLeading) { closeButton.padding() }
        }
    }

    private var placement: some View {
        RealityView { content in
            content.camera = .spatialTracking
            let anchor = AnchorEntity(.plane(.horizontal, classification: .any, minimumBounds: [0.2, 0.2]))
            let holder = Entity()
            holder.name = Self.holderName
            // Bounds in the model's own space are its true size, whatever the viewer did to it.
            let bounds = model.visualBounds(relativeTo: model)
            holder.addChild(model.clone(recursive: true))
            holder.addChild(DimensionGuideEntity.make(for: Bounds(min: bounds.min, max: bounds.max)))
            anchor.addChild(holder)
            content.add(anchor)
            subscriptions.items.append(
                content.subscribe(to: SceneEvents.AnchoredStateChanged.self, on: anchor) { event in
                    isPlaced = event.isAnchored
                }
            )
        } update: { content in
            guard let holder = content.entities.first?.findEntity(named: Self.holderName) else { return }
            holder.scale = SIMD3(repeating: state.scale)
            holder.orientation = simd_quatf(angle: state.yaw, axis: [0, 1, 0])
            holder.findEntity(named: DimensionGuideEntity.name)?.isEnabled = showsDimensions
        }
        .gesture(rotate.simultaneously(with: pinch))
        .ignoresSafeArea()
        .overlay(alignment: .top) { topBar }
        .overlay(alignment: .bottom) { controls }
        .overlay {
            if !isPlaced {
                hint("Move your phone slowly to find the floor or a table.")
            }
        }
    }

    // MARK: - Gestures

    private var rotate: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                let start = dragStartYaw ?? state.yaw
                dragStartYaw = start
                state.yaw = start + Float(value.translation.width) * 0.01
            }
            .onEnded { _ in dragStartYaw = nil }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? state.scale
                pinchStart = start
                state.scale = state.pinched(from: start, by: value.magnification)
            }
            .onEnded { _ in pinchStart = nil }
    }

    // MARK: - Chrome

    private var closeButton: some View {
        CircleIconButton(systemImage: "xmark", label: "Close AR", onStage: true) { dismiss() }
    }

    private var topBar: some View {
        HStack {
            closeButton
            Spacer()
            Label(state.scaleLabel, systemImage: state.isScaleLocked ? "lock.fill" : "lock.open")
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(Theme.Palette.ink.opacity(0.88)))
                .foregroundStyle(.white)
            Spacer()
            CircleIconButton(
                systemImage: showsDimensions ? "ruler.fill" : "ruler",
                label: showsDimensions ? "Hide dimensions" : "Show dimensions",
                onStage: true
            ) { showsDimensions.toggle() }
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var controls: some View {
        VStack(spacing: Theme.Spacing.l) {
            HStack(spacing: 36) {
                controlButton("Rotate", systemImage: "arrow.trianglehead.clockwise.rotate.90") {
                    withAnimation { state.rotate(by: .pi / 4) }
                }
                controlButton(state.isScaleLocked ? "Unlock" : "Lock 1:1", systemImage: state.isScaleLocked ? "lock.open" : "lock") {
                    withAnimation { state.toggleScaleLock() }
                }
            }
            Button("Add to cart · \(product.formattedPrice)") {}
                .buttonStyle(.primary)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.s)
    }

    private func controlButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.Palette.ink.opacity(0.88)))
                Text(title)
                    .font(Theme.Typography.micro)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.Palette.ink.opacity(0.88)))
            }
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15))
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.Palette.ink.opacity(0.88)))
            .padding(.horizontal, 40)
    }

    private static let holderName = "ar-holder"
}

/// Keeps RealityKit event subscriptions alive for the lifetime of a view.
final class SubscriptionBag {
    var items: [EventSubscription] = []
}
