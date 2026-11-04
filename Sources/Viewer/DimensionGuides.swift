import simd

/// Where to draw the width, height and depth lines around a product.
/// Lengths come from the model's own bounds, so the labels show what was measured.
struct DimensionGuide: Equatable {
    enum Axis: CaseIterable {
        case width, height, depth

        /// Unit vector the guide runs along.
        var direction: SIMD3<Float> {
            switch self {
            case .width: [1, 0, 0]
            case .height: [0, 1, 0]
            case .depth: [0, 0, 1]
            }
        }

        /// Direction of the short end ticks, perpendicular to the guide.
        var tickDirection: SIMD3<Float> {
            switch self {
            case .width, .depth: [0, 1, 0]
            case .height: [1, 0, 0]
            }
        }
    }

    let axis: Axis
    let start: SIMD3<Float>
    let end: SIMD3<Float>
    let labelPosition: SIMD3<Float>

    var length: Float { simd_distance(start, end) }
    /// "48 cm"
    var label: String { "\(Dimensions.format(Double(length * 100))) cm" }

    /// The product's bounds grown to include its guides and labels, so the viewer can frame
    /// both and the framing doesn't jump when guides are toggled.
    static func extent(of bounds: Bounds) -> Bounds {
        guides(for: bounds).reduce(bounds) { box, guide in
            box.union(Bounds(points: [guide.start, guide.end, guide.labelPosition]) ?? box)
        }
    }

    /// Guides along the bottom-front edge (width), the front-right edge (height)
    /// and the bottom-right edge (depth), pushed out by `margin` so they never touch the product.
    static func guides(for bounds: Bounds, margin: Float? = nil) -> [DimensionGuide] {
        let lo = bounds.min, hi = bounds.max
        let gap = margin ?? bounds.size.max() * 0.08
        let right = hi.x + gap, front = hi.z + gap
        return [
            DimensionGuide(
                axis: .width,
                start: [lo.x, lo.y, front], end: [hi.x, lo.y, front],
                labelPosition: [(lo.x + hi.x) / 2, lo.y, front + gap]
            ),
            DimensionGuide(
                axis: .height,
                start: [right, lo.y, hi.z], end: [right, hi.y, hi.z],
                labelPosition: [right + gap, (lo.y + hi.y) / 2, hi.z]
            ),
            DimensionGuide(
                axis: .depth,
                start: [right, lo.y, lo.z], end: [right, lo.y, hi.z],
                labelPosition: [right + gap, lo.y, (lo.z + hi.z) / 2]
            ),
        ]
    }
}
