import XCTest
import simd
@testable import Plinth

final class MeshBuilderTests: XCTestCase {
    /// Every non-degenerate triangle's geometric normal must agree with its vertex normals,
    /// i.e. faces wind counter-clockwise when seen from outside.
    private func assertOutwardWinding(_ mesh: MeshData, file: StaticString = #filePath, line: UInt = #line) {
        for t in 0..<mesh.triangleCount {
            let i = (0..<3).map { Int(mesh.indices[t * 3 + $0]) }
            let (a, b, c) = (mesh.positions[i[0]], mesh.positions[i[1]], mesh.positions[i[2]])
            let face = simd_cross(b - a, c - a)
            guard simd_length(face) > 1e-9 else { continue } // apex of a dome
            let vertexNormal = mesh.normals[i[0]] + mesh.normals[i[1]] + mesh.normals[i[2]]
            XCTAssertGreaterThan(simd_dot(face, vertexNormal), 0, "triangle \(t) faces inward", file: file, line: line)
        }
    }

    func testBoxCountsAndBounds() throws {
        let mesh = MeshBuilder.box(size: [0.4, 0.2, 0.1], center: [0, 0.1, 0])
        XCTAssertEqual(mesh.vertexCount, 24)
        XCTAssertEqual(mesh.triangleCount, 12)
        let bounds = try XCTUnwrap(mesh.bounds)
        XCTAssertEqual(bounds.min, [-0.2, 0, -0.05])
        XCTAssertEqual(bounds.max, [0.2, 0.2, 0.05])
        assertOutwardWinding(mesh)
    }

    func testBoxFacesPointTheRightWay() {
        let faces = MeshBuilder.boxFaces(size: [1, 1, 1])
        for (face, mesh) in zip(BoxFace.allCases, faces) {
            XCTAssertEqual(mesh.normals.first, face.axes.normal, "\(face)")
            assertOutwardWinding(mesh)
            for p in mesh.positions {
                XCTAssertEqual(simd_dot(p, face.axes.normal), 0.5, accuracy: 1e-6, "\(face)")
            }
        }
    }

    func testCylinderBoundsAreExactWithMultipleOfFourSegments() throws {
        let mesh = MeshBuilder.cylinder(radius: 0.1, height: 0.3, segments: 12)
        let bounds = try XCTUnwrap(mesh.bounds)
        XCTAssertEqual(bounds.size.x, 0.2, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.y, 0.3, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.z, 0.2, accuracy: 1e-5)
        assertOutwardWinding(mesh)
    }

    func testLatheVertexAndTriangleCounts() {
        let profile = [MeshBuilder.ProfilePoint(0.1, 0), .init(0.12, 0.1), .init(0.08, 0.2)]
        let mesh = MeshBuilder.lathe(profile: profile, segments: 8)
        XCTAssertEqual(mesh.vertexCount, 2 * 2 * 9) // 2 spans × 2 rows × (segments + 1)
        XCTAssertEqual(mesh.triangleCount, 2 * 8 * 2)
        assertOutwardWinding(mesh)
    }

    func testDomeWithApexKeepsOutwardWinding() {
        let dome = (0...8).map { i -> MeshBuilder.ProfilePoint in
            let a = Float(i) / 8 * .pi / 2
            return .init(0.16 * cos(a), 0.2 * sin(a))
        }
        assertOutwardWinding(MeshBuilder.lathe(profile: dome, segments: 16, capBottom: true))
    }

    func testDiscFacing() {
        XCTAssertGreaterThan(MeshBuilder.disc(radius: 1, y: 0, segments: 8, facingUp: true).normals[0].y, 0)
        assertOutwardWinding(MeshBuilder.disc(radius: 1, y: 0, segments: 8, facingUp: true))
        assertOutwardWinding(MeshBuilder.disc(radius: 1, y: 0, segments: 8, facingUp: false))
    }

    func testAppendRebasesIndices() {
        var mesh = MeshBuilder.box(size: [1, 1, 1])
        mesh.append(MeshBuilder.box(size: [1, 1, 1], center: [2, 0, 0]))
        XCTAssertEqual(mesh.indices.max(), 47)
        XCTAssertEqual(mesh.bounds?.size.x, 3)
    }
}
