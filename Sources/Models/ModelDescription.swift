import Foundation
import simd

/// Surface appearance of one model part.
struct MaterialSpec: Equatable {
    /// Base color as 0xRRGGBB.
    var color: UInt32
    var roughness: Float = 0.6
    var metallic: Float = 0
    /// Glows without lighting, e.g. a lamp's diffuser.
    var isEmissive = false
    /// Encoded image (PNG or JPEG) mapped onto the part's UVs.
    var textureData: Data?
}

/// A named piece of a model with its own material.
struct ModelPart: Equatable {
    var name: String
    var mesh: MeshData
    var material: MaterialSpec
}

/// A complete product model in metres, standing on y = 0.
/// Exporters turn this into USDZ; viewers never see this type directly.
struct ModelDescription: Equatable {
    var name: String
    var parts: [ModelPart]

    var bounds: Bounds? {
        parts.compactMap(\.mesh.bounds).reduce(nil) { $0?.union($1) ?? $1 }
    }

    var triangleCount: Int { parts.reduce(0) { $0 + $1.mesh.triangleCount } }
}

/// How much geometric detail to generate. Preview streams first; full replaces it.
enum LevelOfDetail: String, CaseIterable, Codable {
    case preview, full

    /// Steps around a revolved surface. Multiples of 4 keep bounds exact.
    var radialSegments: Int {
        switch self {
        case .preview: 12
        case .full: 64
        }
    }

    /// Steps along a curved profile.
    var curveSteps: Int {
        switch self {
        case .preview: 3
        case .full: 16
        }
    }

    /// Segments for thin round parts such as legs, where facets don't show.
    var smallPartSegments: Int { max(8, radialSegments / 4) }
}
