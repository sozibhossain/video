// Bhoot Bureau picture renderer: still pictures -> moving documentary video.
// Build:  swiftc -O render.swift -o render
// Use:    render <story_folder> <timeline.json>                 full video (with sound if the timeline names one)
//         render <story_folder> <timeline.json> still 12.5 out.jpg   one frame, to check the look
//
// Every shot gets a slow push/pan, a dark grade, candle flicker, drifting fog, film grain and a vignette.
// Texts (captions, dates, names, titles, quotes) are drawn on top and fade in and out.
import AVFoundation
import AppKit
import CoreImage

setbuf(stdout, nil)

struct Shot: Codable {
    var image: String; var from: Double; var to: Double
    var z0: Double?; var z1: Double?            // zoom at start / end (1 = just covers the screen)
    var x0: Double?; var y0: Double?; var x1: Double?; var y1: Double?   // point of interest, 0..1 from top-left
    var fit: String?                            // "cover" (default) or "frame" (small photo shown as a framed print)
    var tone: String?                           // "warm" (default), "cold", "none"
    var flicker: Double?; var dark: Double?; var fog: Double?
    var sat: Double?                            // colour strength, 0 = black and white (default 0.55)
}
struct TextItem: Codable { var text: String; var sub: String?; var from: Double; var to: Double; var style: String }
struct Timeline: Codable {
    var width: Int; var height: Int; var fps: Int; var duration: Double
    var audio: String?; var out: String
    var shots: [Shot]; var texts: [TextItem]
    var crossfade: Double?
}

let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: render <story_folder> <timeline.json> [still <t> <out.jpg>]"); exit(1) }
let root = args[1]
func P(_ p: String) -> String { p.hasPrefix("/") ? p : root + "/" + p }
let tl = try! JSONDecoder().decode(Timeline.self, from: Data(contentsOf: URL(fileURLWithPath: P(args[2]))))
let W = tl.width, H = tl.height, FPS = tl.fps
let Wd = CGFloat(W), Hd = CGFloat(H)
let K = CGFloat(min(W, H)) / 1080.0             // size factor so 9:16 and 16:9 share one design
let vertical = H > W
let screen = CGRect(x: 0, y: 0, width: W, height: H)
let XF = tl.crossfade ?? 0.7
let ci = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])
let shots = tl.shots.sorted { $0.from < $1.from }

// ---- pictures --------------------------------------------------------------------
var imageCache = [String: CIImage]()
func picture(_ path: String) -> CIImage {
    if let c = imageCache[path] { return c }
    if path == "black" { let b = CIImage(color: .black).cropped(to: screen); imageCache[path] = b; return b }
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: P(path)) as CFURL, nil),
          let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("cannot read", path); exit(1) }
    let img = CIImage(cgImage: cg); imageCache[path] = img; return img
}
var bandMaskCache: CIImage?
func bandMask(_ band: CGRect) -> CIImage {      // white inside the band, soft edges at top and bottom
    if let m = bandMaskCache { return m }
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(gray: 0, alpha: 1)); ctx.fill(screen)
    let f = 70 * K
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [CGColor(gray: 0, alpha: 1), CGColor(gray: 1, alpha: 1), CGColor(gray: 1, alpha: 1), CGColor(gray: 0, alpha: 1)] as CFArray,
                       locations: [0, f / band.height, 1 - f / band.height, 1])!
    ctx.saveGState(); ctx.clip(to: band)
    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: band.minY), end: CGPoint(x: 0, y: band.maxY), options: [])
    ctx.restoreGState()
    let m = CIImage(cgImage: ctx.makeImage()!); bandMaskCache = m; return m
}
func lerp(_ a: Double, _ b: Double, _ p: Double) -> CGFloat { CGFloat(a + (b - a) * p) }

func shotImage(_ s: Shot, _ t: Double) -> CIImage {
    let img = picture(s.image)
    let iw = img.extent.width, ih = img.extent.height
    var p = max(0, min(1, (t - s.from) / max(0.01, s.to - s.from + XF)))
    p = 0.5 * p + 0.5 * (p * p * (3 - 2 * p))
    let z = lerp(s.z0 ?? 1.0, s.z1 ?? 1.10, p)
    let fx = lerp(s.x0 ?? 0.5, s.x1 ?? 0.5, p), fy = lerp(s.y0 ?? 0.5, s.y1 ?? 0.5, p)
    var out: CIImage
    if (s.fit ?? "cover") == "frame" {
        // blurred, darkened copy fills the screen; the print sits in the middle
        let bs = max(Wd / iw, Hd / ih) * 1.25
        let bg = img.transformed(by: CGAffineTransform(scaleX: bs, y: bs))
            .transformed(by: CGAffineTransform(translationX: (Wd - iw * bs) / 2, y: (Hd - ih * bs) / 2))
            .clampedToExtent().applyingGaussianBlur(sigma: 28 * Double(K)).cropped(to: screen)
            .applyingFilter("CIColorControls", parameters: [kCIInputBrightnessKey: -0.22, kCIInputSaturationKey: 0.4])
        let target = (vertical ? Wd * 0.64 : Hd * 0.64) * z
        let fs = vertical ? target / iw : target / ih
        let w = iw * fs, h = ih * fs
        let ox = (Wd - w) / 2 + (0.5 - fx) * 60 * K, oy = (Hd - h) / 2 + (fy - 0.5) * 60 * K + Hd * (vertical ? 0.085 : 0.035)
        let photo = img.samplingLinear().transformed(by: CGAffineTransform(scaleX: fs, y: fs))
            .transformed(by: CGAffineTransform(translationX: ox, y: oy))
        let b = 10 * K
        let border = CIImage(color: CIColor(red: 0.86, green: 0.82, blue: 0.72)).cropped(to: CGRect(x: ox - b, y: oy - b, width: w + 2 * b, height: h + 2 * b))
        let shadow = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 0.75))
            .cropped(to: CGRect(x: ox - b, y: oy - b - 14 * K, width: w + 2 * b, height: h + 2 * b))
            .applyingGaussianBlur(sigma: 22 * Double(K))
        out = photo.composited(over: border).composited(over: shadow).composited(over: bg)
    } else if s.fit == "band" {
        // vertical layout: the picture fills a wide band, its blurred copy fills the rest of the screen
        let bs = max(Wd / iw, Hd / ih) * 1.15
        let bg = img.transformed(by: CGAffineTransform(scaleX: bs, y: bs))
            .transformed(by: CGAffineTransform(translationX: (Wd - iw * bs) / 2, y: (Hd - ih * bs) / 2))
            .clampedToExtent().applyingGaussianBlur(sigma: 80 * Double(K)).cropped(to: screen)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0.5])
            .applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: 0.42, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 0.42, z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: 0.42, w: 0)])
        let band = CGRect(x: 0, y: Hd * 0.27, width: Wd, height: Hd * 0.58)
        let sc = band.height / ih * z
        let w = iw * sc, h = ih * sc
        var ox = Wd / 2 - fx * w, oy = band.midY - (1 - fy) * h
        ox = min(0, max(Wd - w, ox)); oy = min(band.minY, max(band.maxY - h, oy))
        let fg = img.samplingLinear().transformed(by: CGAffineTransform(scaleX: sc, y: sc))
            .transformed(by: CGAffineTransform(translationX: ox, y: oy)).cropped(to: band)
        out = fg.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: bg, kCIInputMaskImageKey: bandMask(band)])
    } else {
        let sc = max(Wd / iw, Hd / ih) * z
        let w = iw * sc, h = ih * sc
        var ox = Wd / 2 - fx * w, oy = Hd / 2 - (1 - fy) * h
        ox = min(0, max(Wd - w, ox)); oy = min(0, max(Hd - h, oy))
        out = img.samplingLinear().transformed(by: CGAffineTransform(scaleX: sc, y: sc))
            .transformed(by: CGAffineTransform(translationX: ox, y: oy)).cropped(to: screen)
    }
    // grade
    let fl = (s.flicker ?? 0.035) * (0.55 * sin(t * 7.3) + 0.3 * sin(t * 13.1 + 1.7) + 0.15 * sin(t * 23.7 + 0.4))
    out = out.applyingFilter("CIColorControls", parameters: [
        kCIInputSaturationKey: s.sat ?? 0.55, kCIInputContrastKey: 1.10, kCIInputBrightnessKey: -0.03 - (s.dark ?? 0) + fl])
    let tone = s.tone ?? "warm"
    if tone != "none" {
        let (r, g, b): (CGFloat, CGFloat, CGFloat) = tone == "cold" ? (0.82, 0.95, 1.08) : (1.06, 0.97, 0.84)
        out = out.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: r, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: g, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: b, w: 0)])
    }
    return out.cropped(to: screen)
}
func alpha(_ img: CIImage, _ a: Double) -> CIImage {
    img.applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: CGFloat(a))])
}

// ---- atmosphere ------------------------------------------------------------------
// the generator has random alpha too; flatten it onto black so colour maths stays sane
let noise = CIFilter(name: "CIRandomGenerator")!.outputImage!.composited(over: CIImage(color: .black))
func fogLayer(_ t: Double, scale: CGFloat, speed: CGFloat, dy: CGFloat, strength: CGFloat) -> CIImage {
    noise.samplingLinear()
        .transformed(by: CGAffineTransform(scaleX: scale * K, y: scale * 0.55 * K))
        .transformed(by: CGAffineTransform(translationX: -CGFloat(t) * speed * K, y: dy))
        .cropped(to: screen.insetBy(dx: -200, dy: -200))
        .applyingGaussianBlur(sigma: Double(scale * K) * 0.55).cropped(to: screen)
        .applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 1, y: 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 1, y: 0, z: 0, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBiasVector": CIVector(x: -0.30, y: -0.30, z: -0.28, w: 1)])
        .applyingFilter("CIColorControls", parameters: [kCIInputContrastKey: 1.6, kCIInputBrightnessKey: 0.0])
        .applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: strength, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: strength, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: strength, w: 0)])
}
func grain(_ frame: Int) -> CIImage {
    let ox = CGFloat((frame * 7919) % 613), oy = CGFloat((frame * 104729) % 577)
    return noise.transformed(by: CGAffineTransform(translationX: -ox, y: -oy))
        .transformed(by: CGAffineTransform(scaleX: 1.6 * K, y: 1.6 * K)).cropped(to: screen)
        .applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 0.16, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0.16, y: 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 0.16, y: 0, z: 0, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBiasVector": CIVector(x: 0.42, y: 0.42, z: 0.42, w: 1)])
}

// ---- texts -----------------------------------------------------------------------
func font(_ names: [String], _ size: CGFloat) -> NSFont {
    for n in names { if let f = NSFont(name: n, size: size) { return f } }
    return NSFont.systemFont(ofSize: size)
}
var textCache = [Int: CIImage]()
func textImage(_ idx: Int) -> CIImage {
    if let c = textCache[idx] { return c }
    let item = tl.texts[idx]
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let g = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = g
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.95)
    shadow.shadowBlurRadius = 10 * K; shadow.shadowOffset = NSSize(width: 0, height: -2 * K)
    func para(_ align: NSTextAlignment, _ spacing: CGFloat = 0) -> NSMutableParagraphStyle {
        let p = NSMutableParagraphStyle(); p.alignment = align; p.lineSpacing = spacing; return p
    }
    func draw(_ s: String, _ f: NSFont, _ color: NSColor, _ rect: CGRect, _ align: NSTextAlignment, kern: CGFloat = 0, fromTop: Bool = false) -> CGFloat {
        let a = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: color, .shadow: shadow,
                                                           .paragraphStyle: para(align, f.pointSize * 0.18), .kern: kern])
        let b = a.boundingRect(with: rect.size, options: [.usesLineFragmentOrigin])
        let y = fromTop ? rect.maxY - b.height : rect.minY
        for _ in 0..<2 { a.draw(with: CGRect(x: rect.minX, y: y, width: rect.width, height: b.height), options: [.usesLineFragmentOrigin]) }
        return b.height
    }
    let white = NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.88, alpha: 1)
    let dim = NSColor(calibratedRed: 0.80, green: 0.76, blue: 0.66, alpha: 1)
    let red = NSColor(calibratedRed: 0.72, green: 0.16, blue: 0.12, alpha: 1)
    let serif = ["Baskerville-SemiBold", "Baskerville", "Georgia"], serifIt = ["Baskerville-Italic", "Georgia-Italic"]
    switch item.style {
    case "caption":
        let w = Wd * (vertical ? 0.84 : 0.70)
        _ = draw(item.text, font(serif, 50 * K), white, CGRect(x: (Wd - w) / 2, y: Hd * (vertical ? 0.20 : 0.075), width: w, height: Hd * 0.3), .center)
    case "title":
        let w = Wd * 0.86
        let h = draw(item.text.uppercased(), font(["Didot-Bold", "Baskerville-Bold", "Georgia-Bold"], (vertical ? 92 : 104) * K), white,
                     CGRect(x: (Wd - w) / 2, y: Hd * 0.50, width: w, height: Hd * 0.4), .center, kern: 5 * K)
        _ = h
        if let sub = item.sub {
            _ = draw(sub, font(serifIt, 44 * K), dim, CGRect(x: (Wd - w) / 2, y: Hd * 0.28, width: w, height: Hd * 0.15), .center, kern: 1.5 * K, fromTop: true)
            ctx.setFillColor(red.cgColor); ctx.fill(CGRect(x: Wd / 2 - 70 * K, y: Hd * 0.468, width: 140 * K, height: 3 * K))
        }
    case "date":
        let x = (vertical ? 70 : 110) * K, top = Hd - (vertical ? 250 : 110) * K
        let h = draw(item.text.uppercased(), font(serif, 40 * K), white, CGRect(x: x, y: 0, width: Wd * 0.8, height: top), .left, kern: 4 * K, fromTop: true)
        ctx.setFillColor(red.cgColor); ctx.fill(CGRect(x: x, y: top - h - 14 * K, width: 90 * K, height: 3 * K))
        if let sub = item.sub {
            _ = draw(sub, font(serifIt, 32 * K), dim, CGRect(x: x, y: 0, width: Wd * 0.8, height: top - h - 30 * K), .left, fromTop: true)
        }
    case "name":
        let x = (vertical ? 80 : 130) * K, base = Hd * (vertical ? 0.30 : 0.20)
        ctx.setFillColor(red.cgColor); ctx.fill(CGRect(x: x - 22 * K, y: base - 8 * K, width: 4 * K, height: 118 * K))
        _ = draw(item.text, font(serif, 58 * K), white, CGRect(x: x, y: base + 44 * K, width: Wd * 0.8, height: 90 * K), .left)
        if let sub = item.sub { _ = draw(sub, font(serifIt, 34 * K), dim, CGRect(x: x, y: base - 6 * K, width: Wd * 0.8, height: 60 * K), .left) }
    case "chapter":
        let w = Wd * 0.8
        let h = draw(item.text.uppercased(), font(serif, 46 * K), white, CGRect(x: (Wd - w) / 2, y: Hd * 0.46, width: w, height: Hd * 0.2), .center, kern: 9 * K)
        ctx.setFillColor(red.cgColor); ctx.fill(CGRect(x: Wd / 2 - 45 * K, y: Hd * 0.46 - 22 * K, width: 90 * K, height: 3 * K))
        _ = h
        if let sub = item.sub { _ = draw(sub, font(serifIt, 34 * K), dim, CGRect(x: (Wd - w) / 2, y: 0, width: w, height: Hd * 0.46 - 44 * K), .center, kern: 2 * K, fromTop: true) }
    case "big":
        let w = Wd * 0.9
        let f = font(["Didot-Bold", "Baskerville-Bold", "Georgia-Bold"], 150 * K)
        let a = NSAttributedString(string: item.text.uppercased(), attributes: [.font: f, .kern: 14 * K])
        let h = a.boundingRect(with: CGSize(width: w, height: Hd), options: [.usesLineFragmentOrigin]).height
        _ = draw(item.text.uppercased(), f, white, CGRect(x: (Wd - w) / 2, y: (Hd - h) / 2, width: w, height: h + 10), .center, kern: 14 * K)
    case "quote":
        let w = Wd * (vertical ? 0.84 : 0.66)
        let f = font(serifIt, 74 * K)
        let a = NSAttributedString(string: item.text, attributes: [.font: f, .paragraphStyle: para(.center, 12 * K)])
        let h = a.boundingRect(with: CGSize(width: w, height: Hd), options: [.usesLineFragmentOrigin]).height
        _ = draw(item.text, f, white, CGRect(x: (Wd - w) / 2, y: (Hd - h) / 2, width: w, height: h + 10), .center)
        if let sub = item.sub {
            _ = draw(sub, font(serif, 30 * K), dim, CGRect(x: (Wd - w) / 2, y: (Hd - h) / 2 - 80 * K, width: w, height: 50 * K), .center, kern: 3 * K)
        }
    default: break
    }
    NSGraphicsContext.restoreGraphicsState()
    let img = CIImage(cgImage: ctx.makeImage()!); textCache[idx] = img; return img
}

// ---- one frame -------------------------------------------------------------------
func frame(_ t: Double, _ n: Int) -> CIImage {
    var img = CIImage(color: .black).cropped(to: screen)
    var fog = 1.0
    if let i = shots.lastIndex(where: { $0.from <= t }) {
        let s = shots[i]
        img = shotImage(s, t).composited(over: img)
        fog = s.fog ?? 1.0
        let a = (t - s.from) / XF
        if a < 1 {
            if i > 0 { img = alpha(img, a).composited(over: shotImage(shots[i - 1], t)) }
            else { img = alpha(img, a).composited(over: CIImage(color: .black).cropped(to: screen)) }
        }
    }
    if fog > 0 {
        let f1 = fogLayer(t, scale: 150, speed: 16, dy: 0, strength: CGFloat(0.42 * fog))
        let f2 = fogLayer(t + 400, scale: 90, speed: -9, dy: 333, strength: CGFloat(0.28 * fog))
        img = f1.applyingFilter("CIScreenBlendMode", parameters: [kCIInputBackgroundImageKey: img])
        img = f2.applyingFilter("CIScreenBlendMode", parameters: [kCIInputBackgroundImageKey: img])
    }
    img = img.applyingFilter("CIVignetteEffect", parameters: [
        kCIInputCenterKey: CIVector(x: Wd / 2, y: Hd / 2), kCIInputRadiusKey: max(Wd, Hd) * 0.62,
        kCIInputIntensityKey: 0.95, "inputFalloff": 0.55]).cropped(to: screen)
    for (k, item) in tl.texts.enumerated() where t >= item.from && t <= item.to {
        let fin = item.style == "caption" ? 0.18 : 0.6, fout = item.style == "caption" ? 0.18 : 0.6
        let a = min(1, (t - item.from) / fin, (item.to - t) / fout)
        img = alpha(textImage(k), max(0, a)).composited(over: img)
    }
    img = grain(n).applyingFilter("CIOverlayBlendMode", parameters: [kCIInputBackgroundImageKey: img])
    let fade = min(1, t / 1.6, (tl.duration - t) / 2.2)
    if fade < 1 {
        let f = CGFloat(max(0, fade))
        img = img.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: f, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: f, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: f, w: 0)])
    }
    return img.cropped(to: screen)
}

// ---- output ----------------------------------------------------------------------
if args.count >= 6 && args[3] == "still" {
    let t = Double(args[4])!
    let cg = ci.createCGImage(frame(t, Int(t * Double(FPS))), from: screen)!
    let data = NSBitmapImageRep(cgImage: cg).representation(using: .jpeg, properties: [.compressionFactor: 0.85])!
    try! data.write(to: URL(fileURLWithPath: args[5])); print("wrote", args[5]); exit(0)
}

let outURL = URL(fileURLWithPath: P(tl.out))
let silent = URL(fileURLWithPath: P(tl.out) + ".silent.mp4")
try? FileManager.default.removeItem(at: silent); try? FileManager.default.removeItem(at: outURL)
let writer = try! AVAssetWriter(outputURL: silent, fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 10_000_000]])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
let total = Int(tl.duration * Double(FPS))
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
for i in 0..<total {
    autoreleasepool {
        let img = frame(Double(i) / Double(FPS), i)
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
        ci.render(img, to: pb!, bounds: screen, colorSpace: sRGB)
        while !input.isReadyForMoreMediaData { usleep(2000) }
        adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(FPS)))
    }
    if i % (FPS * 5) == 0 { print("frame \(i)/\(total)") }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
guard writer.status == .completed else { print("video FAILED", String(describing: writer.error)); exit(1) }

if let audio = tl.audio {
    let comp = AVMutableComposition()
    let v = AVURLAsset(url: silent), a = AVURLAsset(url: URL(fileURLWithPath: P(audio)))
    let range = CMTimeRange(start: .zero, duration: v.duration)
    let vt = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try! vt.insertTimeRange(range, of: v.tracks(withMediaType: .video)[0], at: .zero)
    let at = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let ar = CMTimeRange(start: .zero, duration: CMTimeMinimum(v.duration, a.duration))
    try! at.insertTimeRange(ar, of: a.tracks(withMediaType: .audio)[0], at: .zero)
    let export = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetPassthrough)!
    export.outputURL = outURL; export.outputFileType = .mp4; export.shouldOptimizeForNetworkUse = true
    let s2 = DispatchSemaphore(value: 0); export.exportAsynchronously { s2.signal() }; s2.wait()
    guard export.status == .completed else { print("sound FAILED", export.error?.localizedDescription ?? "?"); exit(1) }
    try? FileManager.default.removeItem(at: silent)
} else {
    try! FileManager.default.moveItem(at: silent, to: outURL)
}
print(String(format: "done: %@  %.2f s", outURL.path, tl.duration))
