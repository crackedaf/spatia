import Foundation

/// The scan passes Plinth asks for. Object Capture reconstructs best from a ring of shots
/// at eye level, a second ring from above and, when the product can be turned over, a
/// third ring with it flipped so the underside is covered.
struct CapturePasses: Equatable {
    enum Pass: Int, CaseIterable, Identifiable {
        case eyeLevel, fromAbove, flipped

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .eyeLevel: "Eye level"
            case .fromAbove: "From above"
            case .flipped: "Flip it over"
            }
        }

        var instruction: String {
            switch self {
            case .eyeLevel: "Walk slowly all the way around. Keep the product inside the box."
            case .fromAbove: "Raise the phone and go around again, looking down at about 45°."
            case .flipped: "Turn the product on its side, then go around once more."
            }
        }
    }

    private(set) var current: Pass = .eyeLevel
    private(set) var completed: [Pass] = []

    /// The pass after the current one, if any.
    var next: Pass? { Pass(rawValue: current.rawValue + 1) }

    /// One full ring is the minimum Object Capture can reconstruct from.
    var canFinish: Bool { !completed.isEmpty }

    var isLastPass: Bool { next == nil }

    mutating func completeCurrent() {
        if !completed.contains(current) { completed.append(current) }
    }

    /// Moves on to the next pass. Returns it, or nil when all passes are done.
    @discardableResult
    mutating func advance() -> Pass? {
        completeCurrent()
        guard let next else { return nil }
        current = next
        return next
    }

    func status(of pass: Pass) -> Status {
        if completed.contains(pass) { return .done }
        return pass == current ? .active : .upcoming
    }

    enum Status: Equatable { case done, active, upcoming }
}

/// What to tell the seller while scanning, from the session's feedback.
/// Ordered by importance: lighting ruins a capture, framing just slows it down.
enum CaptureHint: Int, CaseIterable, Comparable {
    case tooDark, lowLight, movingTooFast, tooClose, tooFar, outOfView, notDetected, notFlippable, overCapturing

    var message: String {
        switch self {
        case .tooDark: "It's too dark. Turn on more lights."
        case .lowLight: "More light would help."
        case .movingTooFast: "Slow down a little."
        case .tooClose: "Step back a bit."
        case .tooFar: "Move a little closer."
        case .outOfView: "Keep the product in view."
        case .notDetected: "Point the camera at the product."
        case .notFlippable: "This product doesn't have enough texture to flip. Skip the flipped pass."
        case .overCapturing: "That's plenty from here. Move to a new angle."
        }
    }

    static func < (lhs: CaptureHint, rhs: CaptureHint) -> Bool { lhs.rawValue < rhs.rawValue }

    static func mostImportant(of hints: Set<CaptureHint>) -> CaptureHint? { hints.min() }
}
