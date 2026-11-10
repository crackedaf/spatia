import UIKit
import XCTest
import simd
@testable import Plinth

final class ShapeModelBuilderTests: XCTestCase {
    private func photo(_ color: UIColor, size: CGSize = CGSize(width: 40, height: 20)) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).pngData { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }

    func testBoxMatchesTheEnteredSizeAndStandsOnTheFloor() throws {
        let spec = ShapeSpec(kind: .box, width: 12, height: 20, depth: 8)
        let model = ShapeModelBuilder.make(spec, photos: [:], detail: .full)
        let bounds = try XCTUnwrap(model.bounds)
        XCTAssertEqual(bounds.size.x, 0.12, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.y, 0.20, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.z, 0.08, accuracy: 1e-5)
        XCTAssertEqual(bounds.min.y, 0, accuracy: 1e-6)
        XCTAssertEqual(model.parts.count, 6)
    }

    func testPhotosGoOnTheirFacesAndOtherFacesGetTheFill() {
        let front = photo(.red)
        let model = ShapeModelBuilder.make(ShapeSpec(), photos: [.box(.front): front], fillColor: 0x123456, detail: .preview)
        let byName = Dictionary(uniqueKeysWithValues: model.parts.map { ($0.name, $0.material) })
        XCTAssertEqual(byName["face-front"]?.textureData, front)
        XCTAssertNil(byName["face-back"]?.textureData)
        XCTAssertEqual(byName["face-back"]?.color, 0x123456)
    }

    func testCylinderUsesDiameterForWidthAndDepth() throws {
        let spec = ShapeSpec(kind: .cylinder, width: 7, height: 12, depth: 99)
        XCTAssertEqual(spec.dimensions, Dimensions(width: 7, height: 12, depth: 7))
        let bounds = try XCTUnwrap(ShapeModelBuilder.make(spec, photos: [:], detail: .full).bounds)
        XCTAssertEqual(bounds.size.x, 0.07, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.z, 0.07, accuracy: 1e-5)
        XCTAssertEqual(bounds.size.y, 0.12, accuracy: 1e-5)
    }

    func testLabelHalvesAreNotMirrored() throws {
        let model = ShapeModelBuilder.make(ShapeSpec(kind: .cylinder), photos: [:], detail: .preview)
        let front = try XCTUnwrap(model.parts.first { $0.name == "label-front" }).mesh
        // Seen from the front (+Z), the image's left edge (u = 0) must be on the left (-X).
        let leftmost = try XCTUnwrap(front.positions.indices.min { front.positions[$0].x < front.positions[$1].x })
        let rightmost = try XCTUnwrap(front.positions.indices.max { front.positions[$0].x < front.positions[$1].x })
        XCTAssertLessThan(front.uvs[leftmost].x, front.uvs[rightmost].x)
        XCTAssertTrue(front.positions.allSatisfy { $0.z >= -1e-6 }, "front half faces +Z")
    }

    func testSlotsPerShape() {
        XCTAssertEqual(ShapeSpec(kind: .box).slots.count, 6)
        XCTAssertEqual(ShapeSpec(kind: .cylinder).slots, [.labelFront, .labelBack, .cylinderTop, .cylinderBottom])
        XCTAssertTrue(PhotoSlot.box(.front).isRequired)
        XCTAssertFalse(PhotoSlot.box(.top).isRequired)
    }

    func testSizeValidation() {
        XCTAssertTrue(ShapeSpec(width: 10, height: 10, depth: 10).isValid)
        XCTAssertFalse(ShapeSpec(width: 0.5, height: 10, depth: 10).isValid)
        XCTAssertFalse(ShapeSpec(width: 10, height: 400, depth: 10).isValid)
    }

    func testTextureIsDownscaledButNeverUpscaled() throws {
        let big = try XCTUnwrap(TextureProcessor.texture(from: photo(.blue, size: CGSize(width: 2000, height: 1000)), maxPixels: 256))
        XCTAssertEqual(UIImage(data: big)?.size, CGSize(width: 256, height: 128))
        let small = try XCTUnwrap(TextureProcessor.texture(from: photo(.blue, size: CGSize(width: 100, height: 50)), maxPixels: 256))
        XCTAssertEqual(UIImage(data: small)?.size, CGSize(width: 100, height: 50))
    }

    func testAverageColor() throws {
        let color = try XCTUnwrap(TextureProcessor.averageColor(of: photo(UIColor(red: 1, green: 0, blue: 0, alpha: 1))))
        XCTAssertGreaterThan((color >> 16) & 0xFF, 0xF0)
        XCTAssertLessThan(color & 0xFFFF, 0x0F0F)
    }

    func testShapeBakesThroughTheAssetPipeline() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let spec = ShapeSpec(kind: .box, width: 15, height: 25, depth: 6)
        let manifest = try await AssetBaker(root: root).bake(modelID: "listing", variantID: "default") { detail in
            ShapeModelBuilder.make(spec, photos: [.box(.front): self.photo(.green)], detail: detail)
        }
        XCTAssertEqual(manifest.measuredSize.width, 15, accuracy: 0.05)
        XCTAssertEqual(manifest.measuredSize.height, 25, accuracy: 0.05)
        XCTAssertEqual(manifest.measuredSize.depth, 6, accuracy: 0.05)
        XCTAssertEqual(manifest.files.map(\.tier), [.poster, .preview, .full])
    }
}
