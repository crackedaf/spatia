import SwiftUI

/// Shown instead of AR on devices without world tracking, such as the Simulator.
struct ARUnavailableView: View {
    let product: Product
    let modelURL: URL?

    @Environment(\.dismiss) private var dismiss
    @State private var showsQuickLook = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            Image(systemName: "arkit")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.Palette.onStageSecondary)
                .accessibilityHidden(true)
            VStack(spacing: Theme.Spacing.s) {
                Text("AR isn't available here")
                    .font(Theme.Typography.title)
                Text("Placing the \(product.name.lowercased()) at true size needs an iPhone or iPad with a rear camera. You can still look around the model in Quick Look.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.onStageSecondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: 10) {
                if modelURL != nil {
                    Button("Open in Quick Look") { showsQuickLook = true }
                        .buttonStyle(PrimaryButtonStyle(background: Theme.Palette.onStage, foreground: Theme.Palette.ink))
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
}
