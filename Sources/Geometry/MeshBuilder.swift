import Foundation
import simd

/// Generators for the primitive shapes products are built from.
enum MeshBuilder {
    /// A point on a lathe profile: distance from the Y axis and height, in metres.
    struct ProfilePoint: Equatable {
        var radius: Float
        var y: Float
        init(_ radius: Float, _ y: Float) {
            self.radius = radius
            self.y = y
        }
    }

    /// Revolves a 2D profile around the Y axis.
    ///
    /// - Parameters:
    ///   - profile: points ordered so the outside of the surface is on the right
    ///     when walking along them (bottom to top for an outer wall).
    ///   - segments: steps around the axis. Use a multiple of 4 so the mesh reaches
    ///     its full radius on both the X and Z axes and bounds stay exact.
    ///   - capBottom: close the first profile point with a disc facing down.
    ///   - capTop: close the last profile point with a disc facing up.
    ///   - sweep: angles to revolve through; less than a full turn makes a partial surface,
    ///     e.g. the front half of a label. U runs 0 to 1 across the sweep.
    static func lathe(
        profile: [ProfilePoint],
        segments: Int,
        capBottom: Bool = false,
        capTop: Bool = false,
        sweep: ClosedRange<Float> = 0...(2 * .pi)
    ) -> MeshData {
        precondition(profile.count >= 2, "a lathe profile needs at least two points")
        precondition(segments >= 3, "a lathe needs at least three segments")
        var mesh = MeshData()
        let ring = (0...segments).map { j -> (cos: Float, sin: Float) in
            let angle = sweep.lowerBound + Float(j) / Float(segments) * (sweep.upperBound - sweep.lowerBound)
            return (cos(angle), sin(angle))
        }

        // Each profile span gets its own vertices so creases between spans stay sharp,
        // while normals around the axis stay smooth.
        var travelled: Float = 0
        let totalLength = zip(profile, profile.dropFirst()).reduce(Float(0)) {
            $0 + simd_length(SIMD2($1.1.radius - $1.0.radius, $1.1.y - $1.0.y))
        }
        for (p0, p1) in zip(profile, profile.dropFirst()) {
            let d = SIMD2(p1.radius - p0.radius, p1.y - p0.y)
            let length = simd_length(d)
            guard length > 0 else { continue }
            let n = SIMD2(d.y, -d.x) / length // outward normal in (radius, y)
            let v0 = travelled / max(totalLength, .ulpOfOne)
            travelled += length
            let v1 = travelled / max(totalLength, .ulpOfOne)

            let base = UInt32(mesh.positions.count)
            for (j, a) in ring.enumerated() {
                let u = Float(j) / Float(segments)
                let normal = SIMD3(n.x * a.cos, n.y, n.x * a.sin)
                mesh.positions.append(SIMD3(p0.radius * a.cos, p0.y, p0.radius * a.sin))
                mesh.normals.append(normal)
                mesh.uvs.append(SIMD2(u, 1 - v0))
                mesh.positions.append(SIMD3(p1.radius * a.cos, p1.y, p1.radius * a.sin))
                mesh.normals.append(normal)
                mesh.uvs.append(SIMD2(u, 1 - v1))
            }
            for j in 0..<UInt32(segments) {
                let low = base + j * 2, high = low + 1
                let nextLow = low + 2, nextHigh = low + 3
                mesh.indices += [nextLow, low, high, nextLow, high, nextHigh]
            }
        }

        if capBottom, let first = profile.first, first.radius > 0 {
            mesh.append(disc(radius: first.radius, y: first.y, segments: segments, facingUp: false))
        }
        if capTop, let last = profile.last, last.radius > 0 {
            mesh.append(disc(radius: last.radius, y: last.y, segments: segments, facingUp: true))
        }
        return mesh
    }

    /// Flat disc centred on the Y axis.
    static func disc(radius: Float, y: Float, segments: Int, facingUp: Bool) -> MeshData {
        var mesh = MeshData()
        let normal = SIMD3<Float>(0, facingUp ? 1 : -1, 0)
        mesh.positions.append(SIMD3(0, y, 0))
        mesh.normals.append(normal)
        mesh.uvs.append(SIMD2(0.5, 0.5))
        for j in 0...segments {
            let angle = Float(j) / Float(segments) * 2 * .pi
            let (c, s) = (cos(angle), sin(angle))
            mesh.positions.append(SIMD3(radius * c, y, radius * s))
            mesh.normals.append(normal)
            mesh.uvs.append(SIMD2(0.5 + c / 2, 0.5 - s / 2))
        }
        for j in 1...UInt32(segments) {
            mesh.indices += facingUp ? [0, j + 1, j] : [0, j, j + 1]
        }
        return mesh
    }

    /// Solid cylinder standing on `y`.
    static func cylinder(radius: Float, height: Float, y: Float = 0, segments: Int) -> MeshData {
        lathe(
            profile: [ProfilePoint(radius, y), ProfilePoint(radius, y + height)],
            segments: segments, capBottom: true, capTop: true
        )
    }

    /// The six faces of a box, in the order of `BoxFace.allCases`.
    /// Each face is its own mesh so it can carry its own material (e.g. a photo).
    static func boxFaces(size: SIMD3<Float>, center: SIMD3<Float> = .zero) -> [MeshData] {
        let half = size / 2
        return BoxFace.allCases.map { face in
            let (n, u, v) = face.axes
            let halfN = simd_dot(simd_abs(n), half)
            let halfU = simd_dot(simd_abs(u), half)
            let halfV = simd_dot(simd_abs(v), half)
            var mesh = MeshData()
            for (su, sv) in [(-1, -1), (1, -1), (1, 1), (-1, 1)] as [(Float, Float)] {
                mesh.positions.append(center + n * halfN + u * su * halfU + v * sv * halfV)
                mesh.normals.append(n)
                mesh.uvs.append(SIMD2((su + 1) / 2, 1 - (sv + 1) / 2))
            }
            mesh.indices = [0, 1, 2, 0, 2, 3]
            return mesh
        }
    }

    /// Box as a single mesh.
    static func box(size: SIMD3<Float>, center: SIMD3<Float> = .zero) -> MeshData {
        boxFaces(size: size, center: center).reduce(into: MeshData()) { $0.append($1) }
    }

    /// Box from minimum and maximum corners, which is how product parts are measured.
    static func box(from lo: SIMD3<Float>, to hi: SIMD3<Float>) -> MeshData {
        box(size: hi - lo, center: (lo + hi) / 2)
    }
}

/// Faces of a box. `axes` gives the outward normal and the in-plane U and V axes,
/// with U × V = normal so each face winds counter-clockwise seen from outside.
enum BoxFace: Int, CaseIterable, Codable {
    case front, back, left, right, top, bottom

    var axes: (normal: SIMD3<Float>, u: SIMD3<Float>, v: SIMD3<Float>) {
        switch self {
        case .front: (SIMD3(0, 0, 1), SIMD3(1, 0, 0), SIMD3(0, 1, 0))
        case .back: (SIMD3(0, 0, -1), SIMD3(-1, 0, 0), SIMD3(0, 1, 0))
        case .left: (SIMD3(-1, 0, 0), SIMD3(0, 0, 1), SIMD3(0, 1, 0))
        case .right: (SIMD3(1, 0, 0), SIMD3(0, 0, -1), SIMD3(0, 1, 0))
        case .top: (SIMD3(0, 1, 0), SIMD3(1, 0, 0), SIMD3(0, 0, -1))
        case .bottom: (SIMD3(0, -1, 0), SIMD3(1, 0, 0), SIMD3(0, 0, 1))
        }
    }

    var title: String {
        switch self {
        case .front: "Front"
        case .back: "Back"
        case .left: "Left side"
        case .right: "Right side"
        case .top: "Top"
        case .bottom: "Bottom"
        }
    }
}
