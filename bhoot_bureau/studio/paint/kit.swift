// Small painting kit for code-drawn shadow pictures: layers, soft blur, glow, figures, trees.
import AppKit
import CoreImage

let PW = 2560, PH = 1440
let pw = CGFloat(PW), ph = CGFloat(PH)
let canvas = CGRect(x: 0, y: 0, width: PW, height: PH)
let pci = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }

/// Draw into a transparent layer (origin bottom-left), optionally blurred.
func layer(blur: Double = 0, alpha: CGFloat = 1, _ draw: (CGContext) -> Void) -> CIImage {
    let ctx = CGContext(data: nil, width: PW, height: PH, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(ctx)
    var img = CIImage(cgImage: ctx.makeImage()!)
    if blur > 0 { img = img.clampedToExtent().applyingGaussianBlur(sigma: blur).cropped(to: canvas) }
    if alpha < 1 { img = img.applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: alpha)]) }
    return img
}
func stack(_ layers: [CIImage]) -> CIImage {
    var out = CIImage(color: .black).cropped(to: canvas)
    for l in layers { out = l.composited(over: out) }
    return out
}
func screen(_ top: CIImage, _ bottom: CIImage) -> CIImage { top.applyingFilter("CIScreenBlendMode", parameters: [kCIInputBackgroundImageKey: bottom]) }

func vgrad(_ c: CGContext, _ rect: CGRect, _ stops: [(CGFloat, CGColor)]) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops.map { $0.1 } as CFArray, locations: stops.map { $0.0 })!
    c.saveGState(); c.clip(to: rect)
    c.drawLinearGradient(g, start: CGPoint(x: 0, y: rect.maxY), end: CGPoint(x: 0, y: rect.minY), options: [])
    c.restoreGState()
}
func glow(_ c: CGContext, _ p: CGPoint, _ r: CGFloat, _ color: CGColor) {
    let comps = color.components!
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                       colors: [color, rgb(comps[0], comps[1], comps[2], 0)] as CFArray, locations: [0, 1])!
    c.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: r, options: [])
}
func poly(_ c: CGContext, _ pts: [(CGFloat, CGFloat)], _ color: CGColor) {
    c.setFillColor(color); c.beginPath(); c.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
    for p in pts.dropFirst() { c.addLine(to: CGPoint(x: p.0, y: p.1)) }
    c.closePath(); c.fillPath()
}
/// Smooth closed shape through points.
func blob(_ c: CGContext, _ pts: [(CGFloat, CGFloat)], _ color: CGColor) {
    let n = pts.count; c.setFillColor(color); c.beginPath()
    func P(_ i: Int) -> CGPoint { let p = pts[(i + n) % n]; return CGPoint(x: p.0, y: p.1) }
    c.move(to: P(0))
    for i in 0..<n {
        let p0 = P(i - 1), p1 = P(i), p2 = P(i + 1), p3 = P(i + 2)
        c.addCurve(to: p2, control1: CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6),
                   control2: CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6))
    }
    c.closePath(); c.fillPath()
}
func ellipse(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: CGColor) {
    c.setFillColor(color); c.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
}
var seed: UInt64 = 42
func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 100000) / 100000 }

/// Woman in a long 1890s dress, standing. (x, y) = feet centre, h = height. facing: -1 left, 0 front/back, 1 right
func woman(_ c: CGContext, x: CGFloat, y: CGFloat, h: CGFloat, color: CGColor, facing: CGFloat = 0, bun: Bool = true) {
    let u = h / 100
    blob(c, [(x - 17 * u, y), (x - 14 * u, y + 30 * u), (x - 8 * u, y + 52 * u), (x - 9.5 * u, y + 62 * u), (x - 12 * u, y + 70 * u), (x - 11 * u, y + 78 * u), (x - 4 * u, y + 82 * u),
             (x + 4 * u, y + 82 * u), (x + 11 * u, y + 78 * u), (x + 12 * u, y + 70 * u), (x + 9.5 * u, y + 62 * u), (x + 8 * u, y + 52 * u), (x + 14 * u, y + 30 * u), (x + 17 * u, y)], color)
    c.setFillColor(color); c.fill(CGRect(x: x - 2.6 * u, y: y + 80 * u, width: 5.2 * u, height: 6 * u))        // neck / high collar
    ellipse(c, x + facing * 1.2 * u, y + 91 * u, 5.6 * u, 6.8 * u, color)                                          // head
    if bun { ellipse(c, x - facing * 4.5 * u, y + 97 * u, 3.6 * u, 3.2 * u, color) }
    // arms down the sides
    blob(c, [(x - 12 * u, y + 76 * u), (x - 15.5 * u, y + 60 * u), (x - 14 * u, y + 44 * u), (x - 10.5 * u, y + 45 * u), (x - 10 * u, y + 62 * u)], color)
    blob(c, [(x + 12 * u, y + 76 * u), (x + 15.5 * u, y + 60 * u), (x + 14 * u, y + 44 * u), (x + 10.5 * u, y + 45 * u), (x + 10 * u, y + 62 * u)], color)
}
/// Man in a coat, standing.
func man(_ c: CGContext, x: CGFloat, y: CGFloat, h: CGFloat, color: CGColor, hat: Bool = false, facing: CGFloat = 0) {
    let u = h / 100
    blob(c, [(x - 8 * u, y), (x - 9 * u, y + 44 * u), (x - 13 * u, y + 50 * u), (x - 15 * u, y + 76 * u), (x - 9 * u, y + 83 * u), (x + 9 * u, y + 83 * u), (x + 15 * u, y + 76 * u),
             (x + 13 * u, y + 50 * u), (x + 9 * u, y + 44 * u), (x + 8 * u, y), (x + 1.5 * u, y), (x, y + 40 * u), (x - 1.5 * u, y)], color)
    c.setFillColor(color); c.fill(CGRect(x: x - 3 * u, y: y + 81 * u, width: 6 * u, height: 5 * u))
    ellipse(c, x + facing * 1.2 * u, y + 91.5 * u, 5.8 * u, 7 * u, color)
    if hat { c.fill(CGRect(x: x - 10 * u, y: y + 95.5 * u, width: 20 * u, height: 2 * u)); c.fill(CGRect(x: x - 6 * u, y: y + 96 * u, width: 12 * u, height: 8 * u)) }
    blob(c, [(x - 14 * u, y + 76 * u), (x - 18 * u, y + 58 * u), (x - 16.5 * u, y + 40 * u), (x - 12.5 * u, y + 41 * u), (x - 12 * u, y + 60 * u)], color)
    blob(c, [(x + 14 * u, y + 76 * u), (x + 18 * u, y + 58 * u), (x + 16.5 * u, y + 40 * u), (x + 12.5 * u, y + 41 * u), (x + 12 * u, y + 60 * u)], color)
}
/// Bare winter tree.
func tree(_ c: CGContext, x: CGFloat, y: CGFloat, len: CGFloat, angle: CGFloat, width: CGFloat, color: CGColor, depth: Int = 0) {
    let x2 = x + cos(angle) * len, y2 = y + sin(angle) * len
    c.setStrokeColor(color); c.setLineWidth(width); c.setLineCap(.round)
    c.beginPath(); c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x2, y: y2)); c.strokePath()
    if depth > 7 || len < 10 { return }
    let n = depth < 2 ? 2 : (rnd() < 0.4 ? 3 : 2)
    for i in 0..<n {
        let spread = (CGFloat(i) - CGFloat(n - 1) / 2) * (0.55 + rnd() * 0.35) + (rnd() - 0.5) * 0.3
        tree(c, x: x2, y: y2, len: len * (0.62 + rnd() * 0.18), angle: angle + spread, width: max(1.2, width * 0.66), color: color, depth: depth + 1)
    }
}
func save(_ img: CIImage, _ path: String) {
    let cg = pci.createCGImage(img.cropped(to: canvas), from: canvas)!
    let data = NSBitmapImageRep(cgImage: cg).representation(using: .jpeg, properties: [.compressionFactor: 0.92])!
    try! data.write(to: URL(fileURLWithPath: path)); print("wrote", path)
}
