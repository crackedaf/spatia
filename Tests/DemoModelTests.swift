import XCTest
@testable import Plinth

/// The promise of the app is true size, so every demo model must match its catalog dimensions.
final class DemoModelTests: XCTestCase {
    private func catalog() throws -> [Product] {
        try CatalogLoader.load(in: Bundle(for: AppBundleToken.self))
    }

    func testEveryCatalogModelMatchesItsDimensionsAtEveryDetailLevel() throws {
        for product in try catalog() {
            let modelID = try XCTUnwrap(product.modelID, product.id)
            for detail in LevelOfDetail.allCases {
                let color = try XCTUnwrap(product.defaultVariant.flatMap { UInt32(hexString: $0.color) })
                let model = try XCTUnwrap(DemoModelFactory.make(modelID: modelID, color: color, detail: detail), "\(product.id) \(detail)")
                let size = try XCTUnwrap(model.bounds).size
                let expected = product.dimensions.meters
                XCTAssertEqual(size.x, expected.x, accuracy: 0.001, "\(product.id) \(detail) width")
                XCTAssertEqual(size.y, expected.y, accuracy: 0.001, "\(product.id) \(detail) height")
                XCTAssertEqual(size.z, expected.z, accuracy: 0.001, "\(product.id) \(detail) depth")
                XCTAssertEqual(try XCTUnwrap(model.bounds).min.y, 0, accuracy: 1e-6, "\(product.id) must stand on the floor")
            }
        }
    }

    func testPreviewIsLighterThanFull() throws {
        for id in DemoModelFactory.supportedIDs {
            let preview = try XCTUnwrap(DemoModelFactory.make(modelID: id, color: 0xFFFFFF, detail: .preview))
            let full = try XCTUnwrap(DemoModelFactory.make(modelID: id, color: 0xFFFFFF, detail: .full))
            XCTAssertLessThanOrEqual(preview.triangleCount, full.triangleCount, id)
        }
    }

    func testPartsAreWellFormed() throws {
        for id in DemoModelFactory.supportedIDs {
            let model = try XCTUnwrap(DemoModelFactory.make(modelID: id, color: 0, detail: .full))
            for part in model.parts {
                XCTAssertFalse(part.mesh.isEmpty, "\(id)/\(part.name)")
                XCTAssertEqual(part.mesh.normals.count, part.mesh.vertexCount, "\(id)/\(part.name)")
                XCTAssertEqual(part.mesh.uvs.count, part.mesh.vertexCount, "\(id)/\(part.name)")
                XCTAssertLessThan(Int(part.mesh.indices.max() ?? 0), part.mesh.vertexCount, "\(id)/\(part.name)")
            }
        }
    }

    func testVariantColorIsApplied() throws {
        let model = try XCTUnwrap(DemoModelFactory.make(modelID: "lamp-dome", color: 0x6B8F71, detail: .preview))
        XCTAssertEqual(model.parts.first { $0.name == "shade" }?.material.color, 0x6B8F71)
    }

    func testUnknownModelReturnsNil() {
        XCTAssertNil(DemoModelFactory.make(modelID: "sofa", color: 0, detail: .full))
    }
}
