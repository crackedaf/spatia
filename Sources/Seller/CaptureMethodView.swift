import SwiftUI

/// "How do you want to capture it?" — one card per method, unavailable ones explained.
struct CaptureMethodView: View {
    let draft: ListingDraft
    var capabilities: DeviceCapabilities?

    @State private var selection: CaptureMethod?
    @State private var resolvedCapabilities = DeviceCapabilities(hasCamera: false, supportsObjectCapture: false)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                draftSummary
                Text("How do you want to capture it?")
                    .font(.system(size: 26, weight: .semibold))
                VStack(spacing: Theme.Spacing.m) {
                    ForEach(CaptureMethod.allCases) { method in
                        MethodCard(
                            method: method,
                            availability: resolvedCapabilities.availability(of: method),
                            isSelected: selection == method
                        ) { selection = method }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            NavigationLink {
                destination
            } label: {
                Text("Continue")
            }
            .buttonStyle(.primary)
            .disabled(selection == nil)
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.s)
        }
        .background(Theme.Palette.ground)
        .foregroundStyle(Theme.Palette.ink)
        .navigationTitle("Add a 3D model")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            resolvedCapabilities = capabilities ?? .current
            if selection == nil { selection = resolvedCapabilities.recommendedMethod }
        }
    }

    private var draftSummary: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: draft.category.symbol)
                .font(.system(size: 22))
                .frame(width: 52, height: 52)
                .background(draft.category.tint, in: RoundedRectangle(cornerRadius: Theme.Radius.small))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.name).font(.system(size: 15, weight: .semibold))
                Text("Draft listing · no 3D yet")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.inkSecondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.Palette.hairline))
    }

    @ViewBuilder
    private var destination: some View {
        switch selection {
        case .shapeAndPhotos:
            ShapeCaptureView(draft: draft)
        case .objectCapture:
            ObjectCaptureFlowView(draft: draft)
        default:
            Text("\(selection?.title ?? "") is coming next.")
                .foregroundStyle(Theme.Palette.inkSecondary)
        }
    }
}

private struct MethodCard: View {
    let method: CaptureMethod
    let availability: DeviceCapabilities.Availability
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: method.systemImage)
                    .font(.system(size: 20))
                    .frame(width: 44, height: 44)
                    .background(Theme.Palette.ground, in: RoundedRectangle(cornerRadius: Theme.Radius.small))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(method.title).font(Theme.Typography.headline)
                    Text(method.summary)
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: 0x3D3B37))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(detailLine)
                        .font(Theme.Typography.micro)
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 22))
                    .accessibilityHidden(true)
            }
            .padding(Theme.Spacing.l)
            .multilineTextAlignment(.leading)
            .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card)
                    .strokeBorder(isSelected ? Theme.Palette.ink : Theme.Palette.hairline, lineWidth: isSelected ? 2 : 1)
            )
            .opacity(availability.isAvailable ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!availability.isAvailable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var detailLine: String {
        switch availability {
        case .available(let note): [method.bestFor, note].compactMap { $0 }.joined(separator: " · ")
        case .unavailable(let reason): reason
        }
    }
}
