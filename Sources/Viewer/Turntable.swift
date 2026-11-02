import CoreGraphics
import simd

/// Rotation and zoom of a product on the viewer's turntable, driven by drag and pinch.
/// Kept separate from the view so the limits are easy to test.
struct Turntable: Equatable {
    /// Rotation around the vertical axis, in radians.
    var yaw: Float = -0.5
    /// Tilt towards the viewer, in radians. Clamped so the product never flips over.
    var pitch: Float = 0.2
    /// Zoom factor applied on top of the fit.
    var zoom: Float = 1

    static let pitchRange: ClosedRange<Float> = -0.35...1.1
    static let zoomRange: ClosedRange<Float> = 0.6...2.5
    /// Radians per point dragged.
    static let sensitivity: Float = 0.01

    /// State after dragging by `translation` points from `start`.
    static func dragged(from start: Turntable, by translation: CGSize) -> Turntable {
        var next = start
        next.yaw = start.yaw + Float(translation.width) * sensitivity
        next.pitch = (start.pitch + Float(translation.height) * sensitivity).clamped(to: pitchRange)
        return next
    }

    /// State after pinching by `magnification` from `start`.
    static func pinched(from start: Turntable, by magnification: CGFloat) -> Turntable {
        var next = start
        next.zoom = (start.zoom * Float(magnification)).clamped(to: zoomRange)
        return next
    }

    var orientation: simd_quatf {
        simd_quatf(angle: pitch, axis: [1, 0, 0]) * simd_quatf(angle: yaw, axis: [0, 1, 0])
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
