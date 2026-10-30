import SwiftUI

/// Grid cell for one product: thumbnail, 3D badge, name, size and price.
struct ProductCard: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                ProductThumbnail(product: product)
                    .frame(height: 132)
                    .frame(maxWidth: .infinity)
                if product.has3DModel {
                    Badge3D().padding(10)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(product.name)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Text(product.dimensions.formatted)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.Palette.inkSecondary)
                Text(product.formattedPrice)
                    .font(.system(size: 15, weight: .semibold))
                    .padding(.top, 2)
            }
            .padding(EdgeInsets(top: 10, leading: 12, bottom: 12, trailing: 12))
        }
        .foregroundStyle(Theme.Palette.ink)
        .background(Theme.Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).strokeBorder(Theme.Palette.hairline))
        .accessibilityElement(children: .combine)
    }
}

/// Placeholder art for a product until its rendered poster is available.
struct ProductThumbnail: View {
    let product: Product

    var body: some View {
        ZStack {
            product.category.tint
            Image(systemName: product.category.symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(product.variantColor)
        }
        .accessibilityHidden(true)
    }
}

extension Category {
    /// Light background behind product art.
    var tint: Color {
        switch self {
        case .lamps: Color(hex: 0xECE8E0)
        case .chairs: Color(hex: 0xE4E9E3)
        case .bags: Color(hex: 0xEEE6D8)
        case .decor: Color(hex: 0xEDE4DC)
        case .kitchen: Color(hex: 0xE6E8EC)
        }
    }

    var symbol: String {
        switch self {
        case .lamps: "lamp.table"
        case .chairs: "chair.lounge"
        case .bags: "bag"
        case .decor: "camera.macro"
        case .kitchen: "cup.and.saucer"
        }
    }
}

extension Product {
    /// Color of the default variant, falling back to ink.
    var variantColor: Color {
        guard let hex = defaultVariant.flatMap({ UInt32(hexString: $0.color) }) else {
            return Theme.Palette.ink
        }
        return Color(hex: hex)
    }
}
