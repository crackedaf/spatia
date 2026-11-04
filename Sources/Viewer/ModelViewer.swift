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
        RealityView { content in
            let stage = Entity()
            stage.name = Self.stageName
            content.add(stage)
            content.add(Self.makeCamera())
            content.add(Self.makeKeyLight())
        } update: { content in
            guard let stage = content.entities.first(where: { $0.name == Self.stageName }) else { return }
            Self.show(model, on: stage)
            stage.findEntity(named: DimensionGuideEntity.name)?.isEnabled = showsDimensions
            stage.orientation = turntable.orientation
            stage.scale = SIMD3(repeating: turntable.zoom)
        }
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

    private static let stageName = "stage"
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
    private static func makeCamera() -> Entity {
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = fieldOfView
        let distance = fitRadius / sin(fieldOfView / 2 * .pi / 180) * 1.3
        camera.look(at: .zero, from: [0, 0, distance], relativeTo: nil)
        return camera
    }

    @MainActor
    private static func makeKeyLight() -> Entity {
        let light = DirectionalLight()
        light.light.intensity = 600
        light.look(at: .zero, from: [0.6, 1.2, 0.9], relativeTo: nil)
        return light
    }
}
