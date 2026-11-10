import Foundation
import simd

/// A simple shape fitted to a packaged product: most boxes, tins, jars and bottles
/// are close enough to one of these that photos on the faces read as the product.
struct ShapeSpec: Equatable, Codable {
    enum Kind: String, CaseIterable, Codable, Identifiable {
        case box, cylinder
        var id: String { rawValue }
        var title: String { self == .box ? "Box" : "Cylinder" }
    }

    var kind: Kind = .box
    /// Centimetres. For a cylinder, width is the diameter and depth follows it.
    var width: Double = 20
    var height: Double = 20
    var depth: Double = 10

    var dimensions: Dimensions {
        Dimensions(width: width, height: height, depth: kind == .cylinder ? width : depth)
    }

    var isValid: Bool {
        let d = dimensions
        return [d.width, d.height, d.depth].allSatisfy { $0 >= 1 && $0 <= 300 }
    }

    /// The photos this shape wants, in the order the seller is asked for them.
    var slots: [PhotoSlot] {
        switch kind {
        case .box: BoxFace.allCases.map(PhotoSlot.box)
        case .cylinder: [.labelFront, .labelBack, .cylinderTop, .cylinderBottom]
        }
    }
}

/// One photo a seller provides for a shape.
enum PhotoSlot: Hashable, Codable, Identifiable {
    case box(BoxFace)
    case labelFront, labelBack, cylinderTop, cylinderBottom

    var id: String { title }

    var title: String {
        switch self {
        case .box(let face): face.title
        case .labelFront: "Front of label"
        case .labelBack: "Back of label"
        case .cylinderTop: "Top"
        case .cylinderBottom: "Bottom"
        }
    }

    /// The seller must at least photograph the front.
    var isRequired: Bool { self == .box(.front) || self == .labelFront }
}

/// Turns a `ShapeSpec` and photos into a textured model standing on y = 0.
enum ShapeModelBuilder {
    /// Color for faces without a photo when there are no photos to average.
    static let fallbackColor: UInt32 = 0xE7E2D8

    /// - Parameter photos: encoded images per slot, already sized for `detail`.
    static func make(_ spec: ShapeSpec, photos: [PhotoSlot: Data], fillColor: UInt32? = nil, detail: LevelOfDetail) -> ModelDescription {
        let size = spec.dimensions.meters
        let fill = fillColor ?? fallbackColor
        func material(_ slot: PhotoSlot) -> MaterialSpec {
            MaterialSpec(color: photos[slot] == nil ? fill : 0xFFFFFF, roughness: 0.7, textureData: photos[slot])
        }

        switch spec.kind {
        case .box:
            let faces = MeshBuilder.boxFaces(size: size, center: [0, size.y / 2, 0])
            let parts = zip(BoxFace.allCases, faces).map { face, mesh in
                ModelPart(name: "face-\(face)", mesh: mesh, material: material(.box(face)))
            }
            return ModelDescription(name: "Box", parts: parts)

        case .cylinder:
            let radius = size.x / 2
            let profile = [MeshBuilder.ProfilePoint(radius, 0), MeshBuilder.ProfilePoint(radius, size.y)]
            let halfSegments = detail.radialSegments / 2
            // +Z faces the shopper, so the front half of the label is centred on it.
            let front = mirroredU(MeshBuilder.lathe(profile: profile, segments: halfSegments, sweep: 0...Float.pi))
            let back = mirroredU(MeshBuilder.lathe(profile: profile, segments: halfSegments, sweep: Float.pi...(2 * Float.pi)))
            return ModelDescription(name: "Cylinder", parts: [
                ModelPart(name: "label-front", mesh: front, material: material(.labelFront)),
                ModelPart(name: "label-back", mesh: back, material: material(.labelBack)),
                ModelPart(name: "top", mesh: MeshBuilder.disc(radius: radius, y: size.y, segments: detail.radialSegments, facingUp: true), material: material(.cylinderTop)),
                ModelPart(name: "bottom", mesh: MeshBuilder.disc(radius: radius, y: 0, segments: detail.radialSegments, facingUp: false), material: material(.cylinderBottom)),
            ])
        }
    }

    /// Lathe U runs counter-clockwise seen from above, which reads right-to-left from
    /// outside; flip it so photos aren't mirrored.
    static func mirroredU(_ mesh: MeshData) -> MeshData {
        var copy = mesh
        copy.uvs = mesh.uvs.map { SIMD2(1 - $0.x, $0.y) }
        return copy
    }
}
