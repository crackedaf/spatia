import Foundation
import SceneKit
import UIKit

/// Writes `ModelDescription`s as USDZ and renders poster images.
///
/// RealityKit's `Entity.write(to:)` produces `.reality` files, not USDZ, so export goes
/// through SceneKit's USD writer. Everything SceneKit-specific stays in this file.
enum USDZExporter {
    enum ExportError: Error, Equatable {
        case emptyModel
        case writeFailed
        case renderFailed
    }

    static func export(_ model: ModelDescription, to url: URL) throws {
        guard !model.parts.isEmpty else { throw ExportError.emptyModel }
        try? FileManager.default.removeItem(at: url)
        guard scene(for: model).write(to: url, options: nil, delegate: nil, progressHandler: nil),
              FileManager.default.fileExists(atPath: url.path)
        else { throw ExportError.writeFailed }
    }

    /// Renders a three-quarter view of the model on a transparent background as PNG data.
    static func renderPoster(_ model: ModelDescription, pixels: Int = 360) throws -> Data {
        guard let bounds = model.bounds else { throw ExportError.renderFailed }
        return try renderPoster(scene: scene(for: model), bounds: bounds, pixels: pixels)
    }

    /// Renders a poster for a USDZ made elsewhere (Object Capture, an upload).
    static func renderPoster(usdzAt url: URL, pixels: Int = 360) throws -> Data {
        let scene = try SCNScene(url: url)
        guard let bounds = bounds(of: scene) else { throw ExportError.renderFailed }
        return try renderPoster(scene: scene, bounds: bounds, pixels: pixels)
    }

    /// Triangles across every geometry in a USDZ.
    static func triangleCount(usdzAt url: URL) throws -> Int {
        var count = 0
        try SCNScene(url: url).rootNode.enumerateHierarchy { node, _ in
            for element in node.geometry?.elements ?? [] where element.primitiveType == .triangles {
                count += element.primitiveCount
            }
        }
        return count
    }

    /// World-space bounds of all geometry in a scene.
    static func bounds(of scene: SCNScene) -> Bounds? {
        var result: Bounds?
        scene.rootNode.enumerateHierarchy { node, _ in
            guard node.geometry != nil else { return }
            let (lo, hi) = node.boundingBox
            let corners = (0..<8).map { i -> SIMD3<Float> in
                let local = SIMD3<Float>(i & 1 == 0 ? lo.x : hi.x, i & 2 == 0 ? lo.y : hi.y, i & 4 == 0 ? lo.z : hi.z)
                let world = node.simdWorldTransform * SIMD4(local, 1)
                return SIMD3(world.x, world.y, world.z)
            }
            if let box = Bounds(points: corners) { result = result?.union(box) ?? box }
        }
        return result
    }

    private static func renderPoster(scene: SCNScene, bounds: Bounds, pixels: Int) throws -> Data {
        guard let device = MTLCreateSystemDefaultDevice() else { throw ExportError.renderFailed }
        scene.background.contents = UIColor.clear

        let camera = SCNCamera()
        camera.fieldOfView = 30
        camera.zNear = 0.01
        camera.zFar = 20
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        let radius = simd_length(bounds.size) / 2
        let distance = radius / sin(Float(camera.fieldOfView) / 2 * .pi / 180) * 1.05
        let direction = simd_normalize(SIMD3<Float>(0.75, 0.55, 1))
        let center = bounds.center
        cameraNode.simdPosition = center + direction * distance
        cameraNode.simdLook(at: center)
        scene.rootNode.addChildNode(cameraNode)
        addStudioLights(to: scene)

        let renderer = SCNRenderer(device: device, options: nil)
        renderer.scene = scene
        renderer.pointOfView = cameraNode
        renderer.autoenablesDefaultLighting = false
        let size = CGSize(width: pixels, height: pixels)
        let image = renderer.snapshot(atTime: 0, with: size, antialiasingMode: .multisampling4X)
        // Draw at scale 1 so the PNG is exactly `pixels` square.
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let png = UIGraphicsImageRenderer(size: size, format: format).pngData { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return png
    }

    // MARK: - Scene building

    static func scene(for model: ModelDescription) -> SCNScene {
        let scene = SCNScene()
        let root = SCNNode()
        root.name = model.name
        for part in model.parts where !part.mesh.isEmpty {
            let node = SCNNode(geometry: geometry(part.mesh, material: material(part.material)))
            node.name = part.name
            root.addChildNode(node)
        }
        scene.rootNode.addChildNode(root)
        return scene
    }

    static func geometry(_ mesh: MeshData, material: SCNMaterial) -> SCNGeometry {
        let sources = [
            SCNGeometrySource(vertices: mesh.positions.map { SCNVector3($0.x, $0.y, $0.z) }),
            SCNGeometrySource(normals: mesh.normals.map { SCNVector3($0.x, $0.y, $0.z) }),
            SCNGeometrySource(textureCoordinates: mesh.uvs.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }),
        ]
        let element = SCNGeometryElement(indices: mesh.indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: sources, elements: [element])
        geometry.materials = [material]
        return geometry
    }

    static func material(_ spec: MaterialSpec) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        let color = UIColor(rgb: spec.color)
        if let data = spec.textureData, let image = UIImage(data: data) {
            material.diffuse.contents = image
        } else {
            material.diffuse.contents = color
        }
        material.roughness.contents = NSNumber(value: spec.roughness)
        material.metalness.contents = NSNumber(value: spec.metallic)
        if spec.isEmissive {
            material.emission.contents = color
        }
        return material
    }

    private static func addStudioLights(to scene: SCNScene) {
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 1400
        key.simdEulerAngles = SIMD3(-0.8, 0.6, 0)
        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 600
        scene.rootNode.addChildNode(key)
        scene.rootNode.addChildNode(fill)
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}
