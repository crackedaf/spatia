import RealityKit
import SwiftUI
import UIKit

extension DeviceCapabilities {
    @MainActor
    static var current: DeviceCapabilities {
        DeviceCapabilities(
            hasCamera: UIImagePickerController.isSourceTypeAvailable(.camera),
            supportsObjectCapture: ObjectCaptureSession.isSupported
        )
    }
}
