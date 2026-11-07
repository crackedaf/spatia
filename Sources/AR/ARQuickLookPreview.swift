import ARKit
import QuickLook
import SwiftUI

/// Apple's AR Quick Look for a USDZ file, locked to true size.
///
/// Used where our own AR view can't run. On devices without AR it still opens the
/// model in Quick Look's 3D object mode.
struct ARQuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator { Coordinator(url: url) }

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: QLPreviewController, context: Context) {}

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL

        init(url: URL) { self.url = url }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            let item = ARQuickLookPreviewItem(fileAt: url)
            // Pinch-to-scale would break the true-size promise.
            item.allowsContentScaling = false
            return item
        }
    }
}
