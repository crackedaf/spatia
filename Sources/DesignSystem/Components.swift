import SwiftUI

/// Filled ink button used for the main action on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    var background: Color = Theme.Palette.ink
    var foreground: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.button))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Outlined button for the secondary action next to a primary one.
struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.Palette.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.button)
                    .strokeBorder(tint, lineWidth: 1.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

/// Selectable filter pill.
struct Chip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .padding(.horizontal, 16)
                .frame(height: 36)
                .foregroundStyle(isSelected ? Color.white : Theme.Palette.ink)
                .background(
                    Capsule().fill(isSelected ? Theme.Palette.ink : Theme.Palette.surface)
                )
                .overlay(
                    Capsule().strokeBorder(isSelected ? .clear : Theme.Palette.hairline)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Small "3D" tag shown on products that have a model.
struct Badge3D: View {
    var body: some View {
        Label("3D", systemImage: "cube")
            .font(Theme.Typography.micro)
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 8)
            .frame(height: 24)
            .foregroundStyle(.white)
            .background(Capsule().fill(Theme.Palette.accent))
            .accessibilityLabel("Available in 3D")
    }
}

/// Round icon-only button with a 44 pt target. Always pass an accessibility label.
struct CircleIconButton: View {
    let systemImage: String
    let label: String
    var onStage = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: Theme.minTapTarget, height: Theme.minTapTarget)
                .foregroundStyle(onStage ? Theme.Palette.onStage : Theme.Palette.ink)
                .background(
                    Circle().fill(onStage ? Theme.Palette.stageRaised : Theme.Palette.surface)
                )
                .overlay(Circle().strokeBorder(onStage ? .clear : Theme.Palette.hairline))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Label and value stacked in a bordered card, used for product dimensions.
struct StatCard: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Theme.Palette.inkSecondary)
            Text(value)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.Palette.hairline))
        .accessibilityElement(children: .combine)
    }
}
