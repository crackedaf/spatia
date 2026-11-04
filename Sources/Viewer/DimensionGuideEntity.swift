import RealityKit
import UIKit

/// Builds RealityKit entities for `DimensionGuide`s: thin lines with end ticks and
/// camera-facing labels. Sizes scale with the product so guides read the same on a
/// planter and a sofa. Used by the viewer and by AR.
@MainActor
enum DimensionGuideEntity {
    static let name = "dimension-guides"

    static func make(for bounds: Bounds) -> Entity {
        let root = Entity()
        root.name = name
        let scale = bounds.size.max()
        let thickness = scale * 0.006
        let line = UnlitMaterial(color: UIColor(rgb: 0x60A5FA))

        for guide in DimensionGuide.guides(for: bounds) {
            let along = guide.axis.direction, tick = guide.axis.tickDirection
            let lineSize = along * guide.length + (SIMD3(repeating: 1) - along) * thickness
            let lineEntity = ModelEntity(mesh: .generateBox(size: lineSize), materials: [line])
            lineEntity.position = (guide.start + guide.end) / 2
            root.addChild(lineEntity)

            let tickLength = scale * 0.05
            let tickSize = tick * tickLength + (SIMD3(repeating: 1) - tick) * thickness
            for end in [guide.start, guide.end] {
                let tickEntity = ModelEntity(mesh: .generateBox(size: tickSize), materials: [line])
                tickEntity.position = end
                root.addChild(tickEntity)
            }

            let label = makeLabel(guide.label, textHeight: scale * 0.05)
            label.position = guide.labelPosition
            root.addChild(label)
        }
        return root
    }

    /// White text on a blue pill that always faces the camera.
    static func makeLabel(_ text: String, textHeight: Float) -> Entity {
        let font = UIFont.systemFont(ofSize: CGFloat(textHeight), weight: .semibold)
        let mesh = MeshResource.generateText(text, extrusionDepth: textHeight * 0.02, font: font)
        let glyphs = ModelEntity(mesh: mesh, materials: [UnlitMaterial(color: .white)])
        let textBounds = mesh.bounds
        glyphs.position = [-textBounds.center.x, -textBounds.center.y, textHeight * 0.05]

        let padding = textHeight * 0.45
        let plateHeight = textBounds.extents.y + padding * 2
        let plate = ModelEntity(
            mesh: .generatePlane(width: textBounds.extents.x + padding * 2.4, height: plateHeight, cornerRadius: plateHeight / 2),
            materials: [UnlitMaterial(color: UIColor(rgb: 0x2563EB))]
        )

        let label = Entity()
        label.addChild(plate)
        label.addChild(glyphs)
        label.components.set(BillboardComponent())
        return label
    }
}
