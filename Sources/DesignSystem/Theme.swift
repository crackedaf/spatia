import SwiftUI

/// Design tokens shared by every screen. Values match the review canvas.
enum Theme {
    enum Palette {
        /// Warm off-white page background.
        static let ground = Color(hex: 0xF5F3EE)
        static let surface = Color.white
        static let surfaceMuted = Color(hex: 0xEFECE5)
        /// Primary text and primary buttons.
        static let ink = Color(hex: 0x16161A)
        /// Secondary text; 6:1 on `ground`.
        static let inkSecondary = Color(hex: 0x5C5A55)
        static let hairline = Color(hex: 0xE3DFD6)
        /// Accent for 3D badges and highlights; white text on it passes 4.5:1.
        static let accent = Color(hex: 0xC2410C)
        static let accentDeep = Color(hex: 0x9A3412)
        /// Dark stage behind 3D models.
        static let stage = Color(hex: 0x1B1B1F)
        static let stageRaised = Color(hex: 0x2C2C31)
        static let onStage = Color(hex: 0xF5F3EE)
        static let onStageSecondary = Color(hex: 0xC9C7C1)
        /// Dimension lines and their labels.
        static let measure = Color(hex: 0x2563EB)
        static let measureLine = Color(hex: 0x60A5FA)
    }

    enum Radius {
        static let small: CGFloat = 12
        static let card: CGFloat = 18
        static let button: CGFloat = 16
        static let sheet: CGFloat = 28
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
    }

    /// Built on text styles so every token follows the reader's Dynamic Type size.
    /// At the default size they match the canvas: 28/22/17/15/13/12/11 pt.
    enum Typography {
        static let display = Font.system(.title, weight: .bold)
        static let title = Font.system(.title2, weight: .semibold)
        static let headline = Font.system(.headline)
        static let body = Font.system(.subheadline)
        static let caption = Font.system(.footnote)
        static let micro = Font.system(.caption, weight: .semibold)
        static let mono = Font.system(.caption2, design: .monospaced, weight: .medium)
    }

    /// Minimum tap target from the Human Interface Guidelines.
    static let minTapTarget: CGFloat = 44
}

extension Color {
    /// Creates an opaque color from a 0xRRGGBB literal.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
