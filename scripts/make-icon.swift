// Renders the app icon into an .iconset directory: the ☕ emoji (same glyph as
// the menu bar icon) on a warm, full-bleed rounded tile, following the macOS
// icon grid so the system doesn't wrap it in its own gray placeholder tile.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <output.iconset>\n".utf8))
    exit(1)
}
let outDir = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

// (point size, scale) pairs required by iconutil.
let variants: [(Int, Int)] = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2),
                              (256, 1), (256, 2), (512, 1), (512, 2)]

// macOS icon grid, in units of a 1024 canvas: an 824×824 tile centered with a
// 100-unit margin (room for the drop shadow) and a ~185-unit corner radius.
let tileInset: CGFloat = 100
let cornerRadius: CGFloat = 185.4

// Warm caramel gradient, light at the top to dark at the bottom.
let topColor = NSColor(srgbRed: 0.95, green: 0.78, blue: 0.55, alpha: 1)
let bottomColor = NSColor(srgbRed: 0.66, green: 0.40, blue: 0.20, alpha: 1)

func drawIcon(canvas px: CGFloat) {
    let u = px / 1024  // pixels per grid unit
    let tile = NSRect(x: tileInset * u, y: tileInset * u,
                      width: (1024 - 2 * tileInset) * u, height: (1024 - 2 * tileInset) * u)
    let path = NSBezierPath(roundedRect: tile, xRadius: cornerRadius * u, yRadius: cornerRadius * u)

    // Soft drop shadow beneath the tile.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowOffset = NSSize(width: 0, height: -10 * u)
    shadow.shadowBlurRadius = 20 * u
    shadow.set()
    bottomColor.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Gradient fill (angle 270° runs from the top edge down to the bottom).
    NSGradient(starting: topColor, ending: bottomColor)!.draw(in: path, angle: 270)

    // The cup, centered on the tile and nudged down slightly so the steam
    // above it reads as part of the composition.
    let str = NSAttributedString(
        string: "☕",
        attributes: [.font: NSFont.systemFont(ofSize: 560 * u)]
    )
    let size = str.size()
    str.draw(at: NSPoint(x: (px - size.width) / 2,
                         y: (px - size.height) / 2 - 12 * u))
}

for (points, scale) in variants {
    let px = points * scale
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("could not create bitmap context")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    drawIcon(canvas: CGFloat(px))
    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("could not encode PNG")
    }
    let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
    try png.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
}
