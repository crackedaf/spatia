import ARKit

/// What AR tracking is doing, reduced to what the shopper needs to know.
///
/// ARKit reports tracking per frame; this turns it into one line of guidance and decides
/// whether the placed product can be trusted on screen. While ARKit is unsure where the
/// phone is, the product is hidden rather than drawn in the wrong spot.
enum ARTrackingStatus: Equatable {
    /// The session hasn't delivered a frame yet.
    case starting
    case normal
    /// Tracking is warming up, or there's no surface yet.
    case initializing
    case excessiveMotion
    case insufficientFeatures
    /// Finding the phone's position again after an interruption.
    case relocalizing
    /// The camera stopped, for example while the app is in the background.
    case interrupted

    init(_ state: ARCamera.TrackingState) {
        switch state {
        case .notAvailable:
            self = .starting
        case .normal:
            self = .normal
        case .limited(.excessiveMotion):
            self = .excessiveMotion
        case .limited(.insufficientFeatures):
            self = .insufficientFeatures
        case .limited(.relocalizing):
            self = .relocalizing
        case .limited:
            self = .initializing
        }
    }

    /// Guidance shown over the camera, or nil when nothing needs saying.
    func guidance(isPlaced: Bool) -> String? {
        switch self {
        case .starting:
            return "Starting the camera…"
        case .interrupted:
            return "Camera paused. It picks up again when Spatia is back on screen."
        case .relocalizing:
            return isPlaced
                ? "Point your phone back at where the product was."
                : "Point your phone back at where it was before the camera paused."
        case .excessiveMotion:
            return "Slow down. Move your phone more gently."
        case .insufficientFeatures:
            return "Too dark or too plain here. Point at a lit floor or a table with some texture."
        case .initializing, .normal:
            return isPlaced ? nil : "Move your phone slowly to find the floor or a table."
        }
    }

    /// Whether to offer placing the product again. Relocalizing can fail for good, for
    /// example after walking to another room, and the product stays hidden until it ends.
    var offersPlaceAgain: Bool { self == .relocalizing }

    /// Whether the placed product is drawn. Hidden while the phone's position is unknown,
    /// so the product never shows up floating in the wrong place.
    var showsProduct: Bool {
        switch self {
        case .normal, .initializing, .excessiveMotion, .insufficientFeatures:
            return true
        case .starting, .relocalizing, .interrupted:
            return false
        }
    }
}
