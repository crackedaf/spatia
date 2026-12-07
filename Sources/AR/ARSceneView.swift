import ARKit
import Combine
import RealityKit
import SwiftUI

/// The live camera feed with the product drawn over it, anchored to a real horizontal
/// surface at true size.
///
/// Built on `ARView` rather than `RealityView`. On iOS, `RealityView` doesn't let us set
/// the camera feed as the background, run our own tracking configuration, or hear about
/// tracking changes and interruptions. This view needs all of those.
struct ARSceneView: UIViewRepresentable {
    /// Full-detail model at true size. A copy is placed, leaving the original untouched.
    let model: Entity
    let state: ARPlacementState
    let showsDimensions: Bool
    let showsProduct: Bool
    /// Changing this restarts tracking from scratch, after the session failed.
    let restartCount: Int
    let onPlacedChange: (Bool) -> Void
    let onTrackingChange: (ARTrackingStatus) -> Void
    let onFailure: (Error) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        // The camera image is the scene's background, and everything virtual is drawn over it.
        // ARView also adds, by default, a grounding shadow under content anchored to a plane,
        // light from the room (see `configuration`), and people occlusion when the session
        // provides segmentation.
        view.environment.background = .cameraFeed()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            // With a LiDAR mesh of the room, real furniture in front of the product hides it.
            view.environment.sceneUnderstanding.options.insert(.occlusion)
        }
        view.session.delegate = context.coordinator

        let anchor = AnchorEntity(.plane(.horizontal, classification: .any, minimumBounds: [0.2, 0.2]))
        let holder = Entity()
        // Bounds in the model's own space are its true size, whatever the viewer did to it.
        let bounds = model.visualBounds(relativeTo: model)
        holder.addChild(model.clone(recursive: true))
        holder.addChild(DimensionGuideEntity.make(for: Bounds(min: bounds.min, max: bounds.max)))
        anchor.addChild(holder)
        view.scene.addAnchor(anchor)

        let coordinator = context.coordinator
        coordinator.holder = holder
        coordinator.anchoring = view.scene.subscribe(to: SceneEvents.AnchoredStateChanged.self, on: anchor) { [weak coordinator] event in
            coordinator?.parent.onPlacedChange(event.isAnchored)
        }
        coordinator.restartCount = restartCount
        coordinator.run(view.session)
        apply(to: holder)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        if let holder = coordinator.holder {
            apply(to: holder)
        }
        if restartCount != coordinator.restartCount {
            coordinator.restartCount = restartCount
            coordinator.run(view.session, options: [.resetTracking, .removeExistingAnchors])
        }
    }

    static func dismantleUIView(_ view: ARView, coordinator: Coordinator) {
        coordinator.anchoring?.cancel()
        view.session.pause()
    }

    private func apply(to holder: Entity) {
        holder.scale = SIMD3(repeating: state.scale)
        holder.orientation = simd_quatf(angle: state.yaw, axis: [0, 1, 0])
        holder.isEnabled = showsProduct
        holder.findEntity(named: DimensionGuideEntity.name)?.isEnabled = showsDimensions
    }

    /// World tracking on horizontal surfaces, plus every realism feature this device supports.
    static func configuration(peopleOcclusion: Bool) -> ARWorldTrackingConfiguration {
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal]
        // Light estimation matches the product's brightness to the room. Environment probes
        // built from the camera light it in the room's own colors and give glossy materials
        // real reflections.
        configuration.isLightEstimationEnabled = true
        configuration.environmentTexturing = .automatic
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }
        if peopleOcclusion, ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth) {
            // People walking or reaching in front of the product cover it.
            configuration.frameSemantics.insert(.personSegmentationWithDepth)
        }
        return configuration
    }

    @MainActor
    final class Coordinator: NSObject, ARSessionDelegate {
        var parent: ARSceneView
        var holder: Entity?
        var anchoring: Cancellable?
        var restartCount = 0
        /// Turned off if the session refuses people occlusion alongside the scene mesh.
        private var usesPeopleOcclusion = true

        init(parent: ARSceneView) {
            self.parent = parent
        }

        func run(_ session: ARSession, options: ARSession.RunOptions = []) {
            session.run(ARSceneView.configuration(peopleOcclusion: usesPeopleOcclusion), options: options)
        }

        // ARSession calls its delegate on the main queue, since no delegate queue is set.

        nonisolated func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
            let status = ARTrackingStatus(camera.trackingState)
            MainActor.assumeIsolated { parent.onTrackingChange(status) }
        }

        nonisolated func sessionWasInterrupted(_ session: ARSession) {
            MainActor.assumeIsolated { parent.onTrackingChange(.interrupted) }
        }

        nonisolated func sessionInterruptionEnded(_ session: ARSession) {
            // ARKit resumes by itself and relocalizes if it needs to. Tracking changes after
            // this arrive through the callback above. A short interruption may bring none, so
            // start from the state ARKit has now.
            let status = session.currentFrame.map { ARTrackingStatus($0.camera.trackingState) } ?? .relocalizing
            MainActor.assumeIsolated { parent.onTrackingChange(status) }
        }

        /// Keeps the product where it was placed after an interruption, instead of tracking
        /// restarting from wherever the phone now is.
        nonisolated func sessionShouldAttemptRelocalization(_ session: ARSession) -> Bool { true }

        nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
            MainActor.assumeIsolated {
                if usesPeopleOcclusion, (error as? ARError)?.code == .unsupportedConfiguration {
                    usesPeopleOcclusion = false
                    run(session, options: [.resetTracking, .removeExistingAnchors])
                } else {
                    parent.onFailure(error)
                }
            }
        }
    }
}
