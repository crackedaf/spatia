import SwiftUI

/// Shown instead of AR on devices without world tracking, such as the Simulator, or when
/// Spatia isn't allowed to use the camera.
struct ARUnavailableView: View {
    enum Reason {
        case unsupported
        case cameraDenied
        case cameraRestricted
    }

    let product: Product
    let modelURL: URL?
    var reason: Reason = .unsupported

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showsQuickLook = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            Image(systemName: reason == .unsupported ? "arkit" : "camera")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.Palette.onStageSecondary)
                .accessibilityHidden(true)
            VStack(spacing: Theme.Spacing.s) {
                Text(title)
                    .font(Theme.Typography.title)
                Text(message)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.onStageSecondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: 10) {
                if reason == .cameraDenied, let settings = URL(string: UIApplication.openSettingsURLString) {
                    Button("Open Settings") { openURL(settings) }
                        .buttonStyle(PrimaryButtonStyle(background: Theme.Palette.onStage, foreground: Theme.Palette.ink))
                }
                if modelURL != nil {
                    if reason == .cameraDenied {
                        Button("Open in Quick Look") { showsQuickLook = true }
                            .buttonStyle(SecondaryButtonStyle(tint: Theme.Palette.onStage))
                    } else {
                        Button("Open in Quick Look") { showsQuickLook = true }
                            .buttonStyle(PrimaryButtonStyle(background: Theme.Palette.onStage, foreground: Theme.Palette.ink))
                    }
                }
                Button("Close") { dismiss() }
                    .buttonStyle(SecondaryButtonStyle(tint: Theme.Palette.onStage))
            }
        }
        .foregroundStyle(Theme.Palette.onStage)
        .padding(Theme.Spacing.xl)
        .background(Theme.Palette.stage.ignoresSafeArea())
        .sheet(isPresented: $showsQuickLook) {
            if let modelURL {
                ARQuickLookPreview(url: modelURL)
                    .ignoresSafeArea()
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var title: String {
        switch reason {
        case .unsupported: "AR isn't available here"
        case .cameraDenied: "Camera access is off"
        case .cameraRestricted: "Camera access is restricted"
        }
    }

    private var message: String {
        let name = product.name.lowercased()
        return switch reason {
        case .unsupported:
            "Placing the \(name) at true size needs an iPhone or iPad with a rear camera. You can still look around the model in Quick Look."
        case .cameraDenied:
            "Spatia needs the camera to show the \(name) in your room. Turn on Camera for Spatia in Settings, or look around the model in Quick Look."
        case .cameraRestricted:
            "This device doesn't let Spatia use the camera, so the \(name) can't be placed in your room. You can still look around the model in Quick Look."
        }
    }
}
