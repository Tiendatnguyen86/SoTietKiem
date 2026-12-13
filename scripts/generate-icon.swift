import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: size * 4,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Could not create CGContext")
}

// Flip coordinate system to top-left origin so geometry matches standard UI coordinates.
ctx.translateBy(x: 0, y: CGFloat(size))
ctx.scaleBy(x: 1, y: -1)

let teal = CGColor(red: 15.0 / 255.0, green: 118.0 / 255.0, blue: 110.0 / 255.0, alpha: 1.0)
let offWhite = CGColor(red: 248.0 / 255.0, green: 250.0 / 255.0, blue: 252.0 / 255.0, alpha: 1.0)
let mint = CGColor(red: 204.0 / 255.0, green: 251.0 / 255.0, blue: 241.0 / 255.0, alpha: 1.0)

ctx.setFillColor(teal)
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

func fillRoundedRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, color: CGColor) {
    let path = CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
    ctx.setFillColor(color)
    ctx.addPath(path)
    ctx.fillPath()
}

// Outer ledger passbook
fillRoundedRect(232, 196, 560, 632, 64, color: offWhite)

// Spine + ledger lines
fillRoundedRect(296, 276, 48, 472, 24, color: teal)
fillRoundedRect(404, 304, 300, 44, 22, color: teal)
fillRoundedRect(404, 408, 212, 44, 22, color: teal)
fillRoundedRect(404, 512, 256, 44, 22, color: teal)

// Weekly stamps
for i in 0..<5 {
    let sx = CGFloat(404 + i * 62)
    if i < 4 {
        fillRoundedRect(sx, 636, 44, 88, 18, color: teal)
    } else {
        let rect = CGRect(x: sx, y: 636, width: 44, height: 88)
        let path = CGPath(roundedRect: rect, cornerWidth: 18, cornerHeight: 18, transform: nil)
        ctx.setFillColor(mint)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(teal)
        ctx.setLineWidth(8)
        ctx.addPath(path)
        ctx.strokePath()
    }
}

guard let image = ctx.makeImage() else {
    fatalError("Could not render CGImage")
}

let outputURL = URL(fileURLWithPath: "Resources/AppIcon.png")
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

guard let destination = CGImageDestinationCreateWithURL(
    outputURL as CFURL,
    UTType.png.identifier as CFString,
    1,
    nil
) else {
    fatalError("Could not create PNG destination")
}

CGImageDestinationAddImage(destination, image, nil)
if !CGImageDestinationFinalize(destination) {
    fatalError("Could not finalize AppIcon.png")
}
print("Generated Resources/AppIcon.png (1024x1024)")
