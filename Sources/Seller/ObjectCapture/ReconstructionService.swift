import Foundation
import RealityKit

/// Turns captured photos into a USDZ on the device with PhotogrammetrySession.
/// iOS offers one detail level (`.reduced`), which is sized for phones and AR.
enum ReconstructionService {
    enum Failure: Error, Equatable {
        case unsupported
        case cancelled
        case failed(String)
    }

    static var isSupported: Bool { PhotogrammetrySession.isSupported }

    /// - Parameters:
    ///   - images: folder Object Capture wrote its photos to.
    ///   - output: where to write the USDZ.
    ///   - progress: fraction complete, 0 to 1.
    static func reconstruct(images: URL, to output: URL, progress: @escaping @Sendable (Double) -> Void) async throws {
        guard isSupported else { throw Failure.unsupported }
        var configuration = PhotogrammetrySession.Configuration()
        configuration.featureSensitivity = .normal
        let session = try PhotogrammetrySession(input: images, configuration: configuration)
        try session.process(requests: [.modelFile(url: output, detail: .reduced)])

        for try await message in session.outputs {
            switch message {
            case .requestProgress(_, let fraction):
                progress(fraction)
            case .requestError(_, let error):
                throw Failure.failed(error.localizedDescription)
            case .processingCancelled:
                throw Failure.cancelled
            case .processingComplete:
                progress(1)
                return
            default:
                continue
            }
        }
    }
}
