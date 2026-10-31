import Foundation
import simd

/// Builds the demo store's products from primitives, sized to the catalog in metres.
///
/// Real products come from seller captures; these give the viewer, AR and the
/// streaming pipeline real assets to work with from the first launch.
enum DemoModelFactory {
    typealias P = MeshBuilder.ProfilePoint

    static let supportedIDs = ["lamp-dome", "chair-lounge", "tote-canvas", "planter-ceramic", "kettle-electric", "stool-counter"]

    /// - Parameters:
    ///   - modelID: a product's `modelID`.
    ///   - color: the selected variant's color as 0xRRGGBB.
    static func make(modelID: String, color: UInt32, detail: LevelOfDetail) -> ModelDescription? {
        switch modelID {
        case "lamp-dome": lamp(color, detail)
        case "chair-lounge": chair(color, detail)
        case "tote-canvas": tote(color, detail)
        case "planter-ceramic": planter(color, detail)
        case "kettle-electric": kettle(color, detail)
        case "stool-counter": stool(color, detail)
        default: nil
        }
    }

    // MARK: - Materials

    private static let brushedMetal = MaterialSpec(color: 0xD9D6CF, roughness: 0.35, metallic: 0.8)
    private static let blackMetal = MaterialSpec(color: 0x1F1F24, roughness: 0.4, metallic: 0.6)
    private static let blackPlastic = MaterialSpec(color: 0x1F1F24, roughness: 0.5)
    private static let oak = MaterialSpec(color: 0xB08455, roughness: 0.7)
    private static let leather = MaterialSpec(color: 0x7A5A3A, roughness: 0.6)
    private static let soil = MaterialSpec(color: 0x4A3526, roughness: 1)

    private static func paint(_ color: UInt32, roughness: Float = 0.55) -> MaterialSpec {
        MaterialSpec(color: color, roughness: roughness)
    }

    // MARK: - Products

    /// 32 × 48 × 32 cm
    private static func lamp(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        let shadeBottom: Float = 0.27, shadeTop: Float = 0.48, radius: Float = 0.16
        let dome = (0...d.curveSteps).map { i -> P in
            let a = Float(i) / Float(d.curveSteps) * .pi / 2
            return P(radius * cos(a), shadeBottom + (shadeTop - shadeBottom) * sin(a))
        }
        var metal = MeshBuilder.cylinder(radius: 0.11, height: 0.02, segments: d.radialSegments)
        metal.append(MeshBuilder.cylinder(radius: 0.008, height: shadeBottom - 0.02, y: 0.02, segments: d.smallPartSegments))
        return ModelDescription(name: "Dome Table Lamp", parts: [
            ModelPart(name: "base", mesh: metal, material: brushedMetal),
            ModelPart(name: "shade", mesh: MeshBuilder.lathe(profile: dome, segments: d.radialSegments), material: paint(color, roughness: 0.45)),
            ModelPart(
                name: "diffuser",
                mesh: MeshBuilder.disc(radius: radius - 0.005, y: shadeBottom + 0.001, segments: d.radialSegments, facingUp: false),
                material: MaterialSpec(color: 0xF7E7C6, roughness: 1, isEmissive: true)
            ),
        ])
    }

    /// 72 × 78 × 80 cm
    private static func chair(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        var frame = MeshBuilder.box(from: [-0.32, 0.18, -0.40], to: [0.32, 0.24, 0.36]) // seat base
        for x: Float in [-0.33, 0.33] {
            frame.append(MeshBuilder.box(from: [x - 0.03, 0.44, -0.40], to: [x + 0.03, 0.50, 0.30])) // arm
            frame.append(MeshBuilder.box(from: [x - 0.02, 0.24, 0.24], to: [x + 0.02, 0.44, 0.28])) // arm post
        }
        var legs = MeshData()
        for x: Float in [-0.29, 0.29] {
            for z: Float in [-0.36, 0.32] {
                legs.append(MeshBuilder.cylinder(radius: 0.02, height: 0.18, segments: d.smallPartSegments).translated(by: [x, 0, z]))
            }
        }
        frame.append(legs)
        var upholstery = MeshBuilder.box(from: [-0.30, 0.24, -0.28], to: [0.30, 0.36, 0.40]) // cushion
        upholstery.append(MeshBuilder.box(from: [-0.30, 0.30, -0.40], to: [0.30, 0.78, -0.28])) // back
        return ModelDescription(name: "Low Lounge Chair", parts: [
            ModelPart(name: "frame", mesh: frame, material: oak),
            ModelPart(name: "upholstery", mesh: upholstery, material: paint(color, roughness: 0.9)),
        ])
    }

    /// 40 × 38 × 12 cm
    private static func tote(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        let body = MeshBuilder.box(from: [-0.20, 0, -0.06], to: [0.20, 0.28, 0.06])
        var handles = MeshData()
        for z: Float in [-0.045, 0.045] {
            for x: Float in [-0.08, 0.08] {
                handles.append(MeshBuilder.box(from: [x - 0.0125, 0.26, z - 0.005], to: [x + 0.0125, 0.36, z + 0.005]))
            }
            handles.append(MeshBuilder.box(from: [-0.0925, 0.36, z - 0.005], to: [0.0925, 0.38, z + 0.005]))
        }
        return ModelDescription(name: "Canvas Tote", parts: [
            ModelPart(name: "body", mesh: body, material: paint(color, roughness: 0.95)),
            ModelPart(name: "handles", mesh: handles, material: leather),
        ])
    }

    /// 24 × 22 × 24 cm
    private static func planter(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        // Outer wall curves out from the foot and meets the shoulder vertically,
        // so the widest point is exactly the rim radius.
        let foot = SIMD2<Float>(0.085, 0), control = SIMD2<Float>(0.12, 0.06), shoulder = SIMD2<Float>(0.12, 0.19)
        var profile = (0...d.curveSteps).map { i -> P in
            let t = Float(i) / Float(d.curveSteps)
            let p = (1 - t) * (1 - t) * foot + 2 * (1 - t) * t * control + t * t * shoulder
            return P(p.x, p.y)
        }
        profile += [P(0.12, 0.22), P(0.105, 0.22), P(0.10, 0.18)] // rim, then inner wall
        return ModelDescription(name: "Ceramic Planter", parts: [
            ModelPart(name: "pot", mesh: MeshBuilder.lathe(profile: profile, segments: d.radialSegments, capBottom: true), material: paint(color, roughness: 0.3)),
            ModelPart(name: "soil", mesh: MeshBuilder.disc(radius: 0.10, y: 0.18, segments: d.radialSegments, facingUp: true), material: soil),
        ])
    }

    /// 24 × 25 × 17 cm
    private static func kettle(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        var shoulder = [P(0.085, 0.012), P(0.085, 0.16)]
        shoulder += (1...d.curveSteps).map { i -> P in
            let a = Float(i) / Float(d.curveSteps) * .pi / 2
            return P(0.035 + 0.05 * cos(a), 0.16 + 0.05 * sin(a))
        }
        var body = MeshBuilder.lathe(profile: shoulder, segments: d.radialSegments, capTop: true)
        body.append(MeshBuilder.box(from: [-0.12, 0.10, -0.012], to: [-0.07, 0.13, 0.012])) // spout
        var trim = MeshBuilder.cylinder(radius: 0.085, height: 0.012, segments: d.radialSegments) // base
        trim.append(MeshBuilder.cylinder(radius: 0.015, height: 0.015, y: 0.21, segments: d.smallPartSegments)) // lid knob
        trim.append(MeshBuilder.box(from: [0.105, 0.04, -0.01], to: [0.12, 0.25, 0.01])) // handle grip
        trim.append(MeshBuilder.box(from: [0.03, 0.23, -0.01], to: [0.105, 0.25, 0.01])) // handle top
        trim.append(MeshBuilder.box(from: [0.08, 0.04, -0.01], to: [0.105, 0.06, 0.01])) // handle bottom
        return ModelDescription(name: "Electric Kettle", parts: [
            ModelPart(name: "body", mesh: body, material: MaterialSpec(color: color, roughness: 0.3, metallic: 0.7)),
            ModelPart(name: "trim", mesh: trim, material: blackPlastic),
        ])
    }

    /// 36 × 65 × 36 cm
    private static func stool(_ color: UInt32, _ d: LevelOfDetail) -> ModelDescription {
        var frame = MeshData()
        for x: Float in [-0.1, 0.1] {
            for z: Float in [-0.1, 0.1] {
                frame.append(MeshBuilder.cylinder(radius: 0.012, height: 0.62, segments: d.smallPartSegments).translated(by: [x, 0, z]))
            }
        }
        for c: Float in [-0.1, 0.1] {
            frame.append(MeshBuilder.box(from: [-0.1, 0.24, c - 0.008], to: [0.1, 0.256, c + 0.008]))
            frame.append(MeshBuilder.box(from: [c - 0.008, 0.26, -0.1], to: [c + 0.008, 0.276, 0.1]))
        }
        return ModelDescription(name: "Counter Stool", parts: [
            ModelPart(name: "frame", mesh: frame, material: blackMetal),
            ModelPart(name: "seat", mesh: MeshBuilder.cylinder(radius: 0.18, height: 0.03, y: 0.62, segments: d.radialSegments), material: paint(color, roughness: 0.5)),
        ])
    }
}
