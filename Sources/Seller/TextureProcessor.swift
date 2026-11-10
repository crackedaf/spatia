import UIKit

/// Prepares seller photos as textures: bounded size, JPEG, and a representative color.
enum TextureProcessor {
    /// Longest edge of a face texture for each detail level.
    static func maxPixels(for detail: LevelOfDetail) -> Int {
        switch detail {
        case .preview: 256
        case .full: 1024
        }
    }

    /// Downscales (never upscales) so the longest edge is at most `maxPixels`, then encodes JPEG.
    static func texture(from data: Data, maxPixels: Int, quality: CGFloat = 0.72) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = fittedSize(image.size, maxPixels: CGFloat(maxPixels))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: quality)
    }

    static func fittedSize(_ size: CGSize, maxPixels: CGFloat) -> CGSize {
        let longest = max(size.width, size.height)
        guard longest > maxPixels, longest > 0 else { return CGSize(width: size.width.rounded(), height: size.height.rounded()) }
        let scale = maxPixels / longest
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }

    /// Average color of an image as 0xRRGGBB, used to tint faces the seller didn't photograph.
    static func averageColor(of data: Data) -> UInt32? {
        guard let cgImage = UIImage(data: data)?.cgImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return UInt32(pixel[0]) << 16 | UInt32(pixel[1]) << 8 | UInt32(pixel[2])
    }
}
