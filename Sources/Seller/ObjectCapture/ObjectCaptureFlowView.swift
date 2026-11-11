import RealityKit
import SwiftUI

/// Guided Object Capture: detect the product, scan it in up to three passes, then hand
/// the photos to reconstruction. Needs a device with LiDAR.
struct ObjectCaptureFlowView: View {
    let draft: ListingDraft
    /// Called with the folder of captured images once the session completes.
    var onCaptured: (URL) -> Void = { _ in }

    var body: some View {
        if ObjectCaptureSession.isSupported {
            ObjectCaptureScanner(draft: draft, onCaptured: onCaptured)
        } else {
            ContentUnavailableView {
                Label("Object Capture isn't available", systemImage: "viewfinder")
            } description: {
                Text("Scanning needs an iPhone or iPad with a LiDAR scanner. Use Shape + photos instead; it works on any iPhone.")
            }
            .background(Theme.Palette.ground)
            .navigationTitle("Object Capture")
        }
    }
}

/// Folder layout for one capture.
enum CaptureStorage {
    static func directory(for draft: ListingDraft) -> URL {
        URL.applicationSupportDirectory
            .appendingPathComponent("Captures", isDirectory: true)
            .appendingPathComponent(draft.id.uuidString, isDirectory: true)
    }

    static func images(for draft: ListingDraft) -> URL { directory(for: draft).appendingPathComponent("Images", isDirectory: true) }
    static func checkpoint(for draft: ListingDraft) -> URL { directory(for: draft).appendingPathComponent("Checkpoint", isDirectory: true) }

    /// Object Capture needs an empty images folder to start.
    static func prepareEmpty(for draft: ListingDraft) throws {
        try? FileManager.default.removeItem(at: directory(for: draft))
        try FileManager.default.createDirectory(at: images(for: draft), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: checkpoint(for: draft), withIntermediateDirectories: true)
    }
}

private struct ObjectCaptureScanner: View {
    let draft: ListingDraft
    let onCaptured: (URL) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var session: ObjectCaptureSession?
    @State private var state: ObjectCaptureSession.CaptureState = .initializing
    @State private var passes = CapturePasses()
    @State private var hint: CaptureHint?
    @State private var shots = 0
    @State private var passFinished = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session {
                ObjectCaptureView(session: session)
                    .ignoresSafeArea()
            }
        }
        .overlay(alignment: .top) { header }
        .overlay(alignment: .bottom) { footer }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task { await run() }
    }

    // MARK: - Session

    private func run() async {
        let session = ObjectCaptureSession()
        self.session = session
        do {
            try CaptureStorage.prepareEmpty(for: draft)
        } catch {
            errorMessage = "Not enough space to start a capture."
            return
        }
        var configuration = ObjectCaptureSession.Configuration()
        configuration.checkpointDirectory = CaptureStorage.checkpoint(for: draft)
        session.start(imagesDirectory: CaptureStorage.images(for: draft), configuration: configuration)

        await withTaskGroup(of: Void.self) { group in
            group.addTask { @MainActor in
                for await state in session.stateUpdates {
                    self.state = state
                    if case .completed = state { onCaptured(CaptureStorage.images(for: draft)) }
                    if case .failed = state { errorMessage = "The capture stopped. Try again in steady light." }
                }
            }
            group.addTask { @MainActor in
                for await feedback in session.feedbackUpdates {
                    hint = CaptureHint.mostImportant(of: Set(feedback.compactMap(CaptureHint.init)))
                }
            }
            group.addTask { @MainActor in
                for await count in session.numberOfShotsTakenUpdates { shots = count }
            }
            group.addTask { @MainActor in
                for await done in session.userCompletedScanPassUpdates where done {
                    passes.completeCurrent()
                    passFinished = true
                }
            }
        }
    }

    // MARK: - Chrome

    private var header: some View {
        VStack(spacing: Theme.Spacing.m) {
            HStack {
                CircleIconButton(systemImage: "xmark", label: "Cancel capture", onStage: true) {
                    session?.cancel()
                    dismiss()
                }
                Spacer()
                Text("Object Capture").font(Theme.Typography.headline)
                Spacer()
                Text("\(shots) shots")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(Capsule().fill(Theme.Palette.ink.opacity(0.88)))
            }
            if let message = errorMessage ?? hint?.message ?? instruction {
                Text(message)
                    .font(.system(size: 15))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.Palette.ink.opacity(0.88)))
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var instruction: String? {
        switch state {
        case .initializing: "Getting the camera ready…"
        case .ready: "Put the product on a plain surface and point the camera at it."
        case .detecting: "Adjust the box so it hugs the product, then start."
        case .capturing: passFinished ? "Pass done. Choose what's next." : passes.current.instruction
        case .finishing: "Saving photos…"
        case .completed: "Capture complete."
        case .failed: nil
        @unknown default: nil
        }
    }

    private var footer: some View {
        VStack(spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.s) {
                ForEach(CapturePasses.Pass.allCases) { pass in
                    PassChip(index: pass.rawValue + 1, title: pass.title, status: passes.status(of: pass))
                }
            }
            actions
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.s)
    }

    @ViewBuilder
    private var actions: some View {
        switch state {
        case .ready:
            Button("Detect product") { _ = session?.startDetecting() }
                .buttonStyle(PrimaryButtonStyle(background: .white, foreground: Theme.Palette.ink))
        case .detecting:
            Button("Start capture") { session?.startCapturing() }
                .buttonStyle(PrimaryButtonStyle(background: .white, foreground: Theme.Palette.ink))
        case .capturing where passFinished:
            HStack(spacing: 10) {
                if let next = passes.next {
                    Button(next == .flipped ? "Flip it over" : "Next pass") {
                        passes.advance()
                        passFinished = false
                        if next == .flipped { session?.beginNewScanPassAfterFlip() } else { session?.beginNewScanPass() }
                    }
                    .buttonStyle(SecondaryButtonStyle(tint: .white))
                }
                Button("Finish") { session?.finish() }
                    .buttonStyle(PrimaryButtonStyle(background: .white, foreground: Theme.Palette.ink))
            }
        case .capturing:
            Button("Finish") { session?.finish() }
                .buttonStyle(SecondaryButtonStyle(tint: .white))
                .disabled(!passes.canFinish)
        default:
            EmptyView()
        }
    }
}

private struct PassChip: View {
    let index: Int
    let title: String
    let status: CapturePasses.Status

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(status == .done ? "PASS \(index) ✓" : "PASS \(index)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(status == .active ? Theme.Palette.inkSecondary : Color(hex: 0xB5B3AD))
            Text(title).font(.system(size: 13, weight: .semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .foregroundStyle(status == .active ? Theme.Palette.ink : .white)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.small).fill(status == .active ? Color.white : Theme.Palette.ink.opacity(0.88)))
        .accessibilityElement(children: .combine)
    }
}

extension CaptureHint {
    init?(_ feedback: ObjectCaptureSession.Feedback) {
        switch feedback {
        case .environmentTooDark: self = .tooDark
        case .environmentLowLight: self = .lowLight
        case .movingTooFast: self = .movingTooFast
        case .objectTooClose: self = .tooClose
        case .objectTooFar: self = .tooFar
        case .outOfFieldOfView: self = .outOfView
        case .objectNotDetected: self = .notDetected
        case .objectNotFlippable: self = .notFlippable
        case .overCapturing: self = .overCapturing
        @unknown default: return nil
        }
    }
}
