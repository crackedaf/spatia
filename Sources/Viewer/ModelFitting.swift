import simd

/// Scales and centres a model so any product, a planter or a sofa, fills the viewer
/// the same way. Only the on-screen viewer uses this; AR always shows true size.
enum ModelFitting {
    struct Fit: Equatable {
        var scale: Float
        var translation: SIMD3<Float>
    }

    /// - Parameter targetRadius: radius, in metres, of the sphere the model should fill.
    static func fit(_ bounds: Bounds, targetRadius: Float = 0.2) -> Fit {
        let radius = simd_length(bounds.size) / 2
        guard radius > .ulpOfOne else { return Fit(scale: 1, translation: -bounds.center) }
        let scale = targetRadius / radius
        return Fit(scale: scale, translation: -bounds.center * scale)
    }
}
