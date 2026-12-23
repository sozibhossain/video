// Contact sheet: swift sheet.swift out.jpg img1 img2 ...   (numbered thumbnails, 3 per row)
import AppKit
let a = CommandLine.arguments
let files = Array(a[2...]); let cols = 3, tw = 620, th = 349, pad = 8
let rows = (files.count + cols - 1) / cols
let W = cols * (tw + pad) + pad, H = rows * (th + pad) + pad
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.setFillColor(CGColor(gray: 0.15, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
for (i, f) in files.enumerated() {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: f) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { continue }
    let x = pad + (i % cols) * (tw + pad), y = H - (i / cols + 1) * (th + pad)
    let s = min(CGFloat(tw) / CGFloat(img.width), CGFloat(th) / CGFloat(img.height))
    let w = CGFloat(img.width) * s, h = CGFloat(img.height) * s
    ctx.draw(img, in: CGRect(x: CGFloat(x) + (CGFloat(tw) - w) / 2, y: CGFloat(y) + (CGFloat(th) - h) / 2, width: w, height: h))
    let label = NSAttributedString(string: " \(i + 1)  \(img.width)x\(img.height) ", attributes: [.font: NSFont.boldSystemFont(ofSize: 26), .foregroundColor: NSColor.yellow, .backgroundColor: NSColor.black])
    label.draw(at: CGPoint(x: x + 4, y: y + 4))
}
let data = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.8])!
try! data.write(to: URL(fileURLWithPath: a[1]))
