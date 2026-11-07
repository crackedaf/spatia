import CoreGraphics

/// Scale and rotation of a product placed in AR.
///
/// The product starts locked at true size, the whole point of the app. Unlocking lets
/// the shopper pinch to scale; locking again snaps back to 100% so a scaled product is
/// never mistaken for the real size.
struct ARPlacementState: Equatable {
    var isScaleLocked = true
    var scale: Float = 1
    var yaw: Float = 0

    static let scaleRange: ClosedRange<Float> = 0.5...2

    mutating func toggleScaleLock() {
        isScaleLocked.toggle()
        if isScaleLocked { scale = 1 }
    }

    /// Scale after pinching by `magnification` from `start`. Ignored while locked.
    func pinched(from start: Float, by magnification: CGFloat) -> Float {
        isScaleLocked ? 1 : (start * Float(magnification)).clamped(to: Self.scaleRange)
    }

    mutating func rotate(by radians: Float) {
        yaw = (yaw + radians).truncatingRemainder(dividingBy: 2 * .pi)
    }

    /// "True size · 100%" or "Free scale · 112%"
    var scaleLabel: String {
        isScaleLocked ? "True size · 100%" : "Free scale · \(Int((scale * 100).rounded()))%"
    }
}
