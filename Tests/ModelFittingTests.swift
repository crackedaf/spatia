import XCTest
import simd
@testable import Plinth

final class ModelFittingTests: XCTestCase {
    func testFitCentresTheModel() {
        let bounds = Bounds(min: [-0.36, 0, -0.4], max: [0.36, 0.78, 0.4])
        let fit = ModelFitting.fit(bounds, targetRadius: 0.2)
        let fittedCenter = bounds.center * fit.scale + fit.translation
        XCTAssertEqual(fittedCenter.x, 0, accuracy: 1e-6)
        XCTAssertEqual(fittedCenter.y, 0, accuracy: 1e-6)
        XCTAssertEqual(fittedCenter.z, 0, accuracy: 1e-6)
    }

    func testFitScalesToTheTargetRadius() {
        let bounds = Bounds(min: .zero, max: [0.3, 0.4, 0]) // diagonal 0.5 m, radius 0.25 m
        XCTAssertEqual(ModelFitting.fit(bounds, targetRadius: 0.2).scale, 0.8, accuracy: 1e-6)
    }

    func testSmallAndLargeProductsFillTheSameSpace() {
        let planter = Bounds(min: [-0.12, 0, -0.12], max: [0.12, 0.22, 0.12])
        let chair = Bounds(min: [-0.36, 0, -0.4], max: [0.36, 0.78, 0.4])
        for bounds in [planter, chair] {
            let fit = ModelFitting.fit(bounds, targetRadius: 0.2)
            XCTAssertEqual(simd_length(bounds.size * fit.scale) / 2, 0.2, accuracy: 1e-5)
        }
    }

    func testDegenerateBoundsDoNotDivideByZero() {
        let point = Bounds(min: [1, 1, 1], max: [1, 1, 1])
        XCTAssertEqual(ModelFitting.fit(point).scale, 1)
    }
}
