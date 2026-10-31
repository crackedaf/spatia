import simd

/// A triangle mesh in metres, independent of any rendering framework.
/// Front faces wind counter-clockwise, the convention SceneKit, RealityKit and USD share.
struct MeshData: Equatable {
    var positions: [SIMD3<Float>] = []
    var normals: [SIMD3<Float>] = []
    var uvs: [SIMD2<Float>] = []
    var indices: [UInt32] = []

    var vertexCount: Int { positions.count }
    var triangleCount: Int { indices.count / 3 }
    var isEmpty: Bool { indices.isEmpty }

    /// Axis-aligned bounds, or nil for an empty mesh.
    var bounds: Bounds? { Bounds(points: positions) }

    /// Appends another mesh, re-basing its indices.
    mutating func append(_ other: MeshData) {
        let base = UInt32(positions.count)
        positions += other.positions
        normals += other.normals
        uvs += other.uvs
        indices += other.indices.map { $0 + base }
    }

    /// Returns a copy moved by `offset`.
    func translated(by offset: SIMD3<Float>) -> MeshData {
        var copy = self
        copy.positions = positions.map { $0 + offset }
        return copy
    }
}

/// Axis-aligned bounding box.
struct Bounds: Equatable {
    var min: SIMD3<Float>
    var max: SIMD3<Float>

    init(min: SIMD3<Float>, max: SIMD3<Float>) {
        self.min = min
        self.max = max
    }

    init?(points: [SIMD3<Float>]) {
        guard var lo = points.first else { return nil }
        var hi = lo
        for p in points.dropFirst() {
            lo = simd_min(lo, p)
            hi = simd_max(hi, p)
        }
        self.init(min: lo, max: hi)
    }

    var size: SIMD3<Float> { max - min }
    var center: SIMD3<Float> { (min + max) / 2 }

    func union(_ other: Bounds) -> Bounds {
        Bounds(min: simd_min(min, other.min), max: simd_max(max, other.max))
    }
}
