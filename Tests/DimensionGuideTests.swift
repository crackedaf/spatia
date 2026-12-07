import XCTest
import simd
@testable import Spatia

final class DimensionGuideTests: XCTestCase {
    private let lamp = Bounds(min: [-0.16, 0, -0.16], max: [0.16, 0.48, 0.16])

    func testGuideLengthsMatchTheBounds() {
        let guides = DimensionGuide.guides(for: lamp)
        XCTAssertEqual(guides.map(\.axis), [.width, .height, .depth])
        XCTAssertEqual(guides[0].length, 0.32, accuracy: 1e-6)
        XCTAssertEqual(guides[1].length, 0.48, accuracy: 1e-6)
        XCTAssertEqual(guides[2].length, 0.32, accuracy: 1e-6)
    }

    func testLabelsAreInCentimetres() {
        XCTAssertEqual(DimensionGuide.guides(for: lamp).map(\.label), ["32 cm", "48 cm", "32 cm"])
    }

    func testGuidesRunAlongTheirAxis() {
        for guide in DimensionGuide.guides(for: lamp) {
            let direction = simd_normalize(guide.end - guide.start)
            XCTAssertEqual(simd_dot(direction, guide.axis.direction), 1, accuracy: 1e-6, "\(guide.axis)")
        }
    }

    func testGuidesSitOutsideTheProduct() {
        let margin: Float = 0.02
        let guides = DimensionGuide.guides(for: lamp, margin: margin)
        XCTAssertEqual(guides[0].start.z, lamp.max.z + margin, accuracy: 1e-6) // in front
        XCTAssertEqual(guides[1].start.x, lamp.max.x + margin, accuracy: 1e-6) // to the right
        XCTAssertEqual(guides[2].start.x, lamp.max.x + margin, accuracy: 1e-6)
    }

    func testFractionalLengthsKeepOneDecimal() {
        let tote = Bounds(min: .zero, max: [0.405, 0.38, 0.12])
        XCTAssertEqual(DimensionGuide.guides(for: tote)[0].label, "40.5 cm")
    }

    func testExtentContainsTheProductAndEveryGuide() {
        let extent = DimensionGuide.extent(of: lamp)
        for guide in DimensionGuide.guides(for: lamp) {
            for p in [guide.start, guide.end, guide.labelPosition] {
                XCTAssertTrue(all(p .>= extent.min) && all(p .<= extent.max))
            }
        }
        XCTAssertTrue(all(lamp.min .>= extent.min) && all(lamp.max .<= extent.max))
    }
}
