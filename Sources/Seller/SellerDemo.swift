#if DEBUG
import UIKit

/// Debug-only fixtures so the seller screens can be opened and screenshotted without
/// tapping through pickers: launch with `-sellerDemo shape`.
enum SellerDemo {
    static var requested: String? { UserDefaults.standard.string(forKey: "sellerDemo") }

    static let draft = ListingDraft(name: "Masala Chai Tin", subtitle: "250 g loose leaf", category: .kitchen, price: 449)

    /// A labelled photo per side, so mirrored or rotated textures are obvious.
    static func photos(for spec: ShapeSpec) -> [PhotoSlot: Data] {
        let colors: [UIColor] = [.systemOrange, .systemTeal, .systemIndigo, .systemPink, .systemGreen, .systemBrown]
        return Dictionary(uniqueKeysWithValues: spec.slots.enumerated().map { index, slot in
            (slot, labelImage(slot.title.uppercased(), color: colors[index % colors.count]))
        })
    }

    private static func labelImage(_ text: String, color: UIColor) -> Data {
        let size = CGSize(width: 600, height: 600)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.9) { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 84, weight: .heavy),
                .foregroundColor: UIColor.white,
                .paragraphStyle: style,
            ]
            (text as NSString).draw(in: CGRect(x: 20, y: 220, width: 560, height: 200), withAttributes: attributes)
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 600, height: 40)) // a bar marks the top edge
        }
    }
}
#endif
