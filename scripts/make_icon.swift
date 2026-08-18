import AppKit
import CoreGraphics

let outputDir = "AppIcon.iconset"
try? FileManager.default.removeItem(atPath: outputDir)
try! FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

func render(size: Int) -> Data {
    let scale: CGFloat = 1
    let s = CGFloat(size)
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

    // Squircle background (macOS Big Sur style — corner radius ~22.37% of size)
    let inset = s * 0.10
    let rect = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = (s - 2 * inset) * 0.2237
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Gradient background: dark slate to slightly lighter
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    // GitHub purple gradient
    let colors = [
        CGColor(red: 0.51, green: 0.31, blue: 0.87, alpha: 1),  // #8250df
        CGColor(red: 0.39, green: 0.18, blue: 0.74, alpha: 1),  // #632dbd
    ] as CFArray
    let gradient = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 1])!
    ctx.drawLinearGradient(gradient,
                           start: CGPoint(x: 0, y: s),
                           end: CGPoint(x: 0, y: 0),
                           options: [])
    ctx.restoreGState()

    // Subtle inner border for polish
    ctx.addPath(path)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
    ctx.setLineWidth(max(1, s * 0.004))
    ctx.strokePath()

    // "MD" text
    let nsImage = NSImage(size: NSSize(width: size, height: size))
    let cgImage = ctx.makeImage()!
    nsImage.addRepresentation(NSBitmapImageRep(cgImage: cgImage))

    let finalImage = NSImage(size: NSSize(width: size, height: size))
    finalImage.lockFocus()
    nsImage.draw(in: NSRect(x: 0, y: 0, width: size, height: size))

    let fontSize = s * 0.42
    let font = NSFont.systemFont(ofSize: fontSize, weight: .heavy)
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph,
        .kern: -fontSize * 0.04
    ]
    let text = "MD" as NSString
    let textSize = text.size(withAttributes: attrs)
    let textRect = NSRect(x: 0,
                          y: (s - textSize.height) / 2,
                          width: s,
                          height: textSize.height)
    text.draw(in: textRect, withAttributes: attrs)
    finalImage.unlockFocus()

    let tiff = finalImage.tiffRepresentation!
    let rep = NSBitmapImageRep(data: tiff)!
    return rep.representation(using: .png, properties: [:])!
}

let sizes: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in sizes {
    let data = render(size: px)
    try! data.write(to: URL(fileURLWithPath: "\(outputDir)/\(name)"))
    print("wrote \(name) (\(px)px)")
}
print("done")
