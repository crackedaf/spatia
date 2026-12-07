import ARKit
import AVFoundation
import RealityKit
import SwiftUI

/// Places a product on a real horizontal surface at its true size, over the live camera.
struct ARPlacementView: View {
    let product: Product
    /// Full-detail model at true size. The view places a copy, leaving the original untouched.
    let model: Entity
    /// The same model as a USDZ file, for the Quick Look fallback.
    var modelURL: URL?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var state = ARPlacementState()
    @State private var isPlaced = false
    @State private var showsDimensions = true
    @State private var pinchStart: Float?
    @State private var dragStartYaw: Float?
    @State private var cameraAccess = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var tracking = ARTrackingStatus.starting
    @State private var failure: String?
    @State private var restartCount = 0

    static var isSupported: Bool { ARWorldTrackingConfiguration.isSupported }

    var body: some View {
        content
            .onChange(of: scenePhase) { _, phase in
                // Pick up a camera permission changed in Settings.
                if phase == .active {
                    cameraAccess = AVCaptureDevice.authorizationStatus(for: .video)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if !Self.isSupported {
            ARUnavailableView(product: product, modelURL: modelURL)
        } else {
            switch cameraAccess {
            case .authorized:
                placement
            case .notDetermined:
                // Ask before AR starts, so a refusal lands on a clear message, not a black screen.
                Theme.Palette.stage
                    .ignoresSafeArea()
                    .task {
                        _ = await AVCaptureDevice.requestAccess(for: .video)
                        cameraAccess = AVCaptureDevice.authorizationStatus(for: .video)
                    }
            case .restricted:
                ARUnavailableView(product: product, modelURL: modelURL, reason: .cameraRestricted)
            default:
                ARUnavailableView(product: product, modelURL: modelURL, reason: .cameraDenied)
            }
        }
    }

    private var placement: some View {
        ARSceneView(
            model: model,
            state: state,
            showsDimensions: showsDimensions,
            showsProduct: tracking.showsProduct,
            restartCount: restartCount,
            onPlacedChange: { isPlaced = $0 },
            onTrackingChange: { tracking = $0 },
            onFailure: handle
        )
        .gesture(rotate.simultaneously(with: pinch))
        .ignoresSafeArea()
        .overlay(alignment: .top) { topBar }
        .overlay(alignment: .bottom) { controls }
        .overlay {
            if let failure {
                failureCard(failure)
            } else if let guidance = tracking.guidance(isPlaced: isPlaced) {
                VStack(spacing: Theme.Spacing.m) {
                    hint(guidance)
                    if tracking.offersPlaceAgain {
                        Button(action: restart) {
                            Text("Place again")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.Palette.ink)
                                .padding(.horizontal, 18)
                                .frame(minHeight: Theme.minTapTarget)
                                .background(Capsule().fill(Theme.Palette.onStage))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func handle(_ error: Error) {
        if (error as? ARError)?.code == .cameraUnauthorized {
            cameraAccess = .denied
        } else {
            failure = error.localizedDescription
        }
    }

    private func restart() {
        failure = nil
        isPlaced = false
        tracking = .starting
        restartCount += 1
    }

    // MARK: - Gestures

    private var rotate: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                let start = dragStartYaw ?? state.yaw
                dragStartYaw = start
                state.yaw = start + Float(value.translation.width) * 0.01
            }
            .onEnded { _ in dragStartYaw = nil }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? state.scale
                pinchStart = start
                state.scale = state.pinched(from: start, by: value.magnification)
            }
            .onEnded { _ in pinchStart = nil }
    }

    // MARK: - Chrome

    private var closeButton: some View {
        CircleIconButton(systemImage: "xmark", label: "Close AR", onStage: true) { dismiss() }
    }

    private var topBar: some View {
        HStack {
            closeButton
            Spacer()
            Label(state.scaleLabel, systemImage: state.isScaleLocked ? "lock.fill" : "lock.open")
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(Theme.Palette.ink.opacity(0.88)))
                .foregroundStyle(.white)
            Spacer()
            CircleIconButton(
                systemImage: showsDimensions ? "ruler.fill" : "ruler",
                label: showsDimensions ? "Hide dimensions" : "Show dimensions",
                onStage: true
            ) { showsDimensions.toggle() }
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var controls: some View {
        VStack(spacing: Theme.Spacing.l) {
            HStack(spacing: 36) {
                controlButton("Rotate", systemImage: "arrow.trianglehead.clockwise.rotate.90") {
                    withAnimation { state.rotate(by: .pi / 4) }
                }
                controlButton(state.isScaleLocked ? "Unlock" : "Lock 1:1", systemImage: state.isScaleLocked ? "lock.open" : "lock") {
                    withAnimation { state.toggleScaleLock() }
                }
            }
            Button("Add to cart · \(product.formattedPrice)") {}
                .buttonStyle(.primary)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.s)
    }

    private func controlButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.Palette.ink.opacity(0.88)))
                Text(title)
                    .font(Theme.Typography.micro)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.Palette.ink.opacity(0.88)))
            }
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15))
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.Palette.ink.opacity(0.88)))
            .padding(.horizontal, 40)
    }

    private func failureCard(_ message: String) -> some View {
        VStack(spacing: Theme.Spacing.m) {
            Text("AR stopped")
                .font(.system(size: 17, weight: .semibold))
            Text(message)
                .font(.system(size: 15))
                .multilineTextAlignment(.center)
            Button("Try again", action: restart)
                .buttonStyle(PrimaryButtonStyle(background: Theme.Palette.onStage, foreground: Theme.Palette.ink))
        }
        .foregroundStyle(.white)
        .padding(Theme.Spacing.l)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.Palette.ink.opacity(0.92)))
        .padding(.horizontal, 40)
    }
}
