import AppKit
// thumb <picture> <out.png> <x0> <y0> <width-fraction> "TAG" "LINE 1|LINE 2|LINE 3" [accent line number]
// Cuts a 16:9 window out of the picture (x0, y0 = top-left corner, as fractions), darkens the left side, sets big text there.
let a = CommandLine.arguments
let src = NSImage(contentsOfFile: a[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
let x0 = Double(a[3])!, y0 = Double(a[4])!, wf = Double(a[5])!
let tag = a[6], lines = a[7].components(separatedBy: "|"), accent = a.count > 8 ? Int(a[8])! : 0
let W = 1280, H = 720
let iw = Double(src.width), ih = Double(src.height)
let cw = iw * wf, chh = cw * 9 / 16
let crop = src.cropping(to: CGRect(x: iw * x0, y: ih * y0, width: cw, height: chh))!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.interpolationQuality = .high
ctx.draw(crop, in: CGRect(x: 0, y: 0, width: W, height: H))
let cs = CGColorSpaceCreateDeviceRGB()
func grad(_ c: [CGFloat], _ l: [CGFloat], _ p0: CGPoint, _ p1: CGPoint) {
    ctx.drawLinearGradient(CGGradient(colorSpace: cs, colorComponents: c, locations: l, count: l.count)!, start: p0, end: p1, options: [])
}
grad([0, 0, 0, 0.93, 0, 0, 0, 0.80, 0, 0, 0, 0], [0, 0.36, 0.66], CGPoint(x: 0, y: 0), CGPoint(x: W, y: 0))      // left side dark
grad([0, 0, 0, 0.55, 0, 0, 0, 0], [0, 1], CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 220))                                // bottom
grad([0, 0, 0, 0.45, 0, 0, 0, 0], [0, 1], CGPoint(x: 0, y: H), CGPoint(x: 0, y: H - 160))                            // top
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
let impact = NSFont(name: "Impact", size: 138) ?? NSFont.boldSystemFont(ofSize: 130)
let red = NSColor(red: 0.86, green: 0.10, blue: 0.08, alpha: 1), cream = NSColor(red: 0.98, green: 0.95, blue: 0.86, alpha: 1)
let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.9); sh.shadowBlurRadius = 14; sh.shadowOffset = NSSize(width: 0, height: -5)
var y = CGFloat(H) - 118
// tag: red box with small caps
let tagAttr: [NSAttributedString.Key: Any] = [.font: NSFont(name: "Impact", size: 40) ?? NSFont.boldSystemFont(ofSize: 38), .foregroundColor: NSColor.white, .kern: 2.5]
let ts = (tag as NSString).size(withAttributes: tagAttr)
red.setFill(); NSBezierPath(rect: NSRect(x: 56, y: y - 8, width: ts.width + 36, height: ts.height + 14)).fill()
(tag as NSString).draw(at: NSPoint(x: 74, y: y - 2), withAttributes: tagAttr)
y -= 28
for (i, line) in lines.enumerated() {
    var f = impact
    let maxW: CGFloat = 700
    var sz = (line as NSString).size(withAttributes: [.font: f, .kern: 1.0])
    if sz.width > maxW { f = NSFont(name: "Impact", size: 138 * maxW / sz.width)!; sz = (line as NSString).size(withAttributes: [.font: f, .kern: 1.0]) }
    y -= f.pointSize * 1.04
    let attr: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: (i + 1 == accent ? NSColor(red: 1.0, green: 0.82, blue: 0.18, alpha: 1) : cream),
                                               .kern: 1.0, .shadow: sh]
    (line as NSString).draw(at: NSPoint(x: 56, y: y), withAttributes: attr)
}
let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
print("wrote", a[2])
