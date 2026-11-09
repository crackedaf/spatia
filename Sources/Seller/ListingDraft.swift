import Foundation

/// A product a seller is preparing, before it has a 3D model and is published.
struct ListingDraft: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    var subtitle = ""
    var category: Category = .decor
    /// Whole rupees.
    var price = 0
    var colorName = "Default"

    var isComplete: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && price > 0
    }
}

/// How a seller turns a physical product into a 3D model.
enum CaptureMethod: String, CaseIterable, Codable, Identifiable {
    /// Fit a box or cylinder at the product's size and wrap photos onto it.
    case shapeAndPhotos
    /// Scan the product with Object Capture and reconstruct a full mesh.
    case objectCapture
    /// Bring a USDZ made elsewhere.
    case uploadFile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shapeAndPhotos: "Shape + photos"
        case .objectCapture: "Object Capture"
        case .uploadFile: "Upload a file"
        }
    }

    var summary: String {
        switch self {
        case .shapeAndPhotos: "Pick a box or cylinder, type its size, take a photo of each side. We wrap the photos onto the shape."
        case .objectCapture: "Walk around the product and the phone builds a full 3D mesh with real-world scale."
        case .uploadFile: "Already have a model from a 3D artist? We measure it and prepare it for streaming."
        }
    }

    var bestFor: String {
        switch self {
        case .shapeAndPhotos: "Best for boxes, jars, bottles"
        case .objectCapture: "Best for lamps, shoes, chairs"
        case .uploadFile: "USDZ"
        }
    }

    var systemImage: String {
        switch self {
        case .shapeAndPhotos: "cube"
        case .objectCapture: "viewfinder"
        case .uploadFile: "square.and.arrow.up"
        }
    }
}

/// What this device can do, injected so the method picker can be tested.
struct DeviceCapabilities: Equatable {
    var hasCamera: Bool
    /// Object Capture needs a LiDAR scanner (iPhone Pro, iPad Pro).
    var supportsObjectCapture: Bool

    enum Availability: Equatable {
        case available(note: String?)
        case unavailable(reason: String)

        var isAvailable: Bool {
            if case .available = self { return true }
            return false
        }
    }

    func availability(of method: CaptureMethod) -> Availability {
        switch method {
        case .shapeAndPhotos:
            hasCamera ? .available(note: "Any iPhone") : .available(note: "Uses photos from your library on this device")
        case .objectCapture:
            supportsObjectCapture ? .available(note: "LiDAR scanner found") : .unavailable(reason: "Needs an iPhone or iPad with LiDAR")
        case .uploadFile:
            .available(note: nil)
        }
    }

    /// Object Capture gives the best result where it is supported; otherwise shape + photos.
    var recommendedMethod: CaptureMethod {
        supportsObjectCapture ? .objectCapture : .shapeAndPhotos
    }
}
