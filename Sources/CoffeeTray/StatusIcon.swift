import AppKit
import CoreImage

/// Renders the coffee-cup icon to an NSImage for the status item.
///
/// Emoji glyphs render as full-color bitmaps that ignore `.foregroundColor`, so
/// we can't just draw the emoji in gray for the idle state. Instead we rasterize
/// the full-color emoji and run it through Core Image to desaturate it, which
/// only touches the glyph's own pixels and leaves the transparent background
/// alone (template mode would turn it solid black).
///
/// - `active == true`  → full-color emoji.
/// - `active == false` → soft grayscale emoji.
enum StatusIcon {

    private static let pointSize = NSSize(width: 18, height: 18)
    /// Rasterize at 2x so the icon stays crisp on Retina menu bars.
    private static let scale: CGFloat = 2

    /// Opacity of the idle icon. Well below 1 so the light gray reads as "soft".
    private static let idleAlpha: CGFloat = 0.55

    private static let activeImage: NSImage = makeImage(grayscale: false)
    private static let idleImage: NSImage = makeImage(grayscale: true)

    static func image(active: Bool) -> NSImage {
        active ? activeImage : idleImage
    }

    private static func makeImage(grayscale: Bool) -> NSImage {
        guard let cg = renderEmoji() else { return NSImage(size: pointSize) }
        let output = grayscale ? (desaturate(cg) ?? cg) : cg
        let image = NSImage(cgImage: output, size: pointSize)
        image.isTemplate = false
        return image
    }

    /// Desaturate and slightly fade the image, preserving its alpha channel.
    private static func desaturate(_ cg: CGImage) -> CGImage? {
        var image = CIImage(cgImage: cg)
        image = image.applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: 0.0,
            kCIInputBrightnessKey: 0.2,
            kCIInputContrastKey: 0.6,
        ])
        image = image.applyingFilter("CIColorMatrix", parameters: [
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: idleAlpha),
        ])
        return CIContext().createCGImage(image, from: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
    }

    /// Render the ☕ emoji to a bitmap at status-item size × `scale`.
    private static func renderEmoji() -> CGImage? {
        let pxW = Int(pointSize.width * scale), pxH = Int(pointSize.height * scale)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pxW, pixelsHigh: pxH,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return nil }
        rep.size = pointSize

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14)
        ]
        let str = NSAttributedString(string: "☕", attributes: attrs)
        let textSize = str.size()
        str.draw(at: NSPoint(
            x: (pointSize.width - textSize.width) / 2,
            y: (pointSize.height - textSize.height) / 2
        ))

        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage
    }
}
