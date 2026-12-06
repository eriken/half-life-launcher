// Draws the launcher's app icon and writes an .iconset folder.
// Usage: swift scripts/make-icon.swift <output.iconset>
// Then: iconutil -c icns <output.iconset>
//
// The same icon is used by the Dock, Finder, Spotlight and Raycast: they all
// read CFBundleIconFile from the app bundle.
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.removeItem(at: out)
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

// Draws on a 1024×1024 canvas; scaled for each size.
func draw(in ctx: CGContext) {
    // macOS icon grid: 824pt body centred on the canvas, ~185pt corner radius.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Drop shadow under the body.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.45).cgColor)
    ctx.addPath(shape)
    ctx.setFillColor(rgb(0x16181b).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()

    // Dark steel background.
    let bg = CGGradient(colorsSpace: nil, colors: [rgb(0x34383d).cgColor, rgb(0x121417).cgColor] as CFArray,
                        locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    // Warm glow behind the crowbar.
    let glow = CGGradient(colorsSpace: nil, colors: [rgb(0xff8a2a, 0.55).cgColor, rgb(0xff8a2a, 0).cgColor] as CFArray,
                          locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 540), startRadius: 0,
                           endCenter: CGPoint(x: 512, y: 540), endRadius: 420, options: [])

    // Hazard stripes along the bottom edge.
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 100, y: 100, width: 824, height: 110))
    ctx.setFillColor(rgb(0xf2a516).cgColor)
    ctx.fill(CGRect(x: 100, y: 100, width: 824, height: 110))
    ctx.setFillColor(rgb(0x1a1a1a).cgColor)
    var x: CGFloat = -40
    while x < 1000 {
        let stripe = CGMutablePath()
        stripe.move(to: CGPoint(x: x, y: 100))
        stripe.addLine(to: CGPoint(x: x + 55, y: 100))
        stripe.addLine(to: CGPoint(x: x + 165, y: 210))
        stripe.addLine(to: CGPoint(x: x + 110, y: 210))
        stripe.closeSubpath()
        ctx.addPath(stripe)
        x += 110
    }
    ctx.fillPath()
    ctx.restoreGState()

    // Crowbar: a diagonal shaft with a hook at the top and a bent claw at the bottom.
    let bar = CGMutablePath()
    bar.move(to: CGPoint(x: 330, y: 280))                       // claw tip
    bar.addLine(to: CGPoint(x: 300, y: 330))                    // claw bend
    bar.addLine(to: CGPoint(x: 640, y: 720))                    // shaft
    bar.addArc(center: CGPoint(x: 690, y: 676), radius: 66,     // hook
               startAngle: .pi * 0.77, endAngle: -.pi * 0.12, clockwise: true)

    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Dark outline for contrast, then the red-orange paint, then a highlight.
    ctx.addPath(bar)
    ctx.setStrokeColor(rgb(0x0b0b0c, 0.85).cgColor)
    ctx.setLineWidth(96)
    ctx.strokePath()

    ctx.addPath(bar)
    ctx.setStrokeColor(rgb(0xd9441e).cgColor)
    ctx.setLineWidth(64)
    ctx.strokePath()

    ctx.saveGState()
    ctx.translateBy(x: -9, y: 9)
    ctx.addPath(bar)
    ctx.setStrokeColor(rgb(0xff8a5c, 0.7).cgColor)
    ctx.setLineWidth(16)
    ctx.strokePath()
    ctx.restoreGState()

    // Thin top highlight on the body edge.
    ctx.restoreGState()
    ctx.addPath(CGPath(roundedRect: body.insetBy(dx: 2, dy: 2), cornerWidth: 183, cornerHeight: 183, transform: nil))
    ctx.setStrokeColor(rgb(0xffffff, 0.08).cgColor)
    ctx.setLineWidth(4)
    ctx.strokePath()
}

func png(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let gc = NSGraphicsContext(bitmapImageRep: rep)!
    let ctx = gc.cgContext
    ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    draw(in: ctx)
    gc.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    try png(size: base).write(to: out.appendingPathComponent("icon_\(base)x\(base).png"))
    try png(size: base * 2).write(to: out.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
