import RealityKit
import SwiftUI

/// Interactive 3D view of a product: drag to rotate, pinch to zoom.
///
/// Pass the model at true size; the viewer fits it to the frame without changing it.
struct ModelViewer: View {
    let model: Entity?
    /// Draw width, height and depth guides measured from the model.
    var showsDimensions = false

    @State private var turntable = Turntable()
    @State private var gestureStart: Turntable?

    var body: some View {
        StageView(model: model, showsDimensions: showsDimensions, turntable: turntable)
            .gesture(drag.simultaneously(with: pinch))
            .accessibilityElement()
            .accessibilityLabel("3D model")
            .accessibilityHint("Drag to rotate, pinch to zoom")
            .accessibilityAdjustableAction { direction in
                turntable.yaw += direction == .increment ? 0.4 : -0.4
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                let start = gestureStart ?? turntable
                gestureStart = start
                turntable = .dragged(from: start, by: value.translation)
            }
            .onEnded { _ in gestureStart = nil }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = gestureStart ?? turntable
                gestureStart = start
                turntable = .pinched(from: start, by: value.magnification)
            }
            .onEnded { _ in gestureStart = nil }
    }

    private static let fitName = "fit"

    /// Replaces whatever is on the stage with `model`, fitted to the view.
    @MainActor
    static func show(_ model: Entity?, on stage: Entity) {
        let current = stage.findEntity(named: fitName)?.children.first
        guard current !== model else { return }
        stage.children.removeAll()
        guard let model else { return }

        let fit = Entity()
        fit.name = fitName
        let bounds = model.visualBounds(relativeTo: nil)
        let trueBounds = Bounds(min: bounds.min, max: bounds.max)
        let result = ModelFitting.fit(DimensionGuide.extent(of: trueBounds), targetRadius: fitRadius)
        fit.scale = SIMD3(repeating: result.scale)
        fit.position = result.translation
        model.removeFromParent()
        fit.addChild(model)
        // Guides live in the model's own (true-size) space so their labels show real measurements.
        fit.addChild(DimensionGuideEntity.make(for: trueBounds))
        stage.addChild(fit)
    }

    /// Fitted models fill a sphere of `fitRadius`; the camera sits far enough back to frame it
    /// with a margin, at eye level like a product photo. The turntable supplies the tilt.
    static let fitRadius: Float = 0.2
    static let fieldOfView: Float = 40

    @MainActor
    fileprivate static func makeCamera() -> Entity {
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = fieldOfView
        let distance = fitRadius / sin(fieldOfView / 2 * .pi / 180) * 1.3
        camera.look(at: .zero, from: [0, 0, distance], relativeTo: nil)
        return camera
    }

    @MainActor
    fileprivate static func makeKeyLight() -> Entity {
        let light = DirectionalLight()
        light.light.intensity = 600
        light.look(at: .zero, from: [0.6, 1.2, 0.9], relativeTo: nil)
        return light
    }
}

/// Draws the viewer's stage with `ARView` in non-AR mode.
///
/// Not `RealityView`. Once the app has shown a RealityView, every AR view opened after it
/// draws black where the camera feed should be, even after the RealityView is gone.
private struct StageView: UIViewRepresentable {
    let model: Entity?
    let showsDimensions: Bool
    let turntable: Turntable

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(UIColor(Theme.Palette.stage))
        // Camera effects are for AR; on a product stage they only soften the model.
        view.renderOptions.formUnion([.disableMotionBlur, .disableDepthOfField, .disableCameraGrain])
        let root = AnchorEntity(world: .zero)
        let stage = Entity()
        root.addChild(stage)
        root.addChild(ModelViewer.makeCamera())
        root.addChild(ModelViewer.makeKeyLight())
        view.scene.addAnchor(root)
        context.coordinator.stage = stage
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        guard let stage = context.coordinator.stage else { return }
        ModelViewer.show(model, on: stage)
        stage.findEntity(named: DimensionGuideEntity.name)?.isEnabled = showsDimensions
        stage.orientation = turntable.orientation
        stage.scale = SIMD3(repeating: turntable.zoom)
    }

    final class Coordinator {
        var stage: Entity?
    }
}
