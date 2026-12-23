import AppKit
import CoreImage

@main struct Main { static func main() {
    let out = CommandLine.arguments[1]
    // ---------- p03 grave in snow ----------
    seed = 7
    let sky = layer { c in vgrad(c, canvas, [(0, rgb(0.07, 0.09, 0.14)), (0.55, rgb(0.20, 0.24, 0.31)), (1, rgb(0.36, 0.38, 0.42))]) }
    let moon = layer(blur: 30) { c in glow(c, CGPoint(x: pw * 0.74, y: ph * 0.80), 330, rgb(0.85, 0.88, 0.95, 0.55)); ellipse(c, pw * 0.74, ph * 0.80, 46, 46, rgb(0.93, 0.94, 0.97, 0.95)) }
    let farHill = layer(blur: 6) { c in
        blob(c, [(-100, ph * 0.52), (pw * 0.2, ph * 0.60), (pw * 0.45, ph * 0.55), (pw * 0.7, ph * 0.62), (pw + 100, ph * 0.54), (pw + 100, -100), (-100, -100)], rgb(0.24, 0.27, 0.33))
        // small church far away
        let cx = pw * 0.30, cy = ph * 0.585
        let dark = rgb(0.10, 0.11, 0.15)
        c.setFillColor(dark); c.fill(CGRect(x: cx - 60, y: cy, width: 120, height: 62))
        poly(c, [(cx - 70, cy + 62), (cx, cy + 108), (cx + 70, cy + 62)], dark)
        c.fill(CGRect(x: cx - 16, y: cy + 62, width: 32, height: 86)); poly(c, [(cx - 20, cy + 148), (cx, cy + 215), (cx + 20, cy + 148)], dark)
        c.setFillColor(rgb(0.95, 0.75, 0.40, 0.9)); c.fill(CGRect(x: cx - 34, y: cy + 16, width: 12, height: 22)); c.fill(CGRect(x: cx + 22, y: cy + 16, width: 12, height: 22))
    }
    let farTrees = layer(blur: 2.5) { c in
        for i in 0..<9 { let x = pw * (0.03 + 0.118 * CGFloat(i)) + rnd() * 80; if abs(x - pw * 0.30) < 190 { continue }
            tree(c, x: x, y: ph * 0.55 + rnd() * 30, len: 95 + rnd() * 60, angle: .pi / 2 + (rnd() - 0.5) * 0.2, width: 9, color: rgb(0.09, 0.10, 0.13)) }
    }
    let snow = layer(blur: 3) { c in
        blob(c, [(-100, ph * 0.40), (pw * 0.25, ph * 0.46), (pw * 0.5, ph * 0.41), (pw * 0.8, ph * 0.47), (pw + 100, ph * 0.42), (pw + 100, -100), (-100, -100)], rgb(0.52, 0.56, 0.64))
        vgrad(c, CGRect(x: 0, y: 0, width: pw, height: ph * 0.36), [(0, rgb(0.52, 0.56, 0.64, 0)), (1, rgb(0.20, 0.23, 0.30, 0.9))])
    }
    let nearTree = layer(blur: 1.2) { c in
        tree(c, x: pw * 0.115, y: ph * 0.16, len: 330, angle: .pi / 2 - 0.06, width: 44, color: rgb(0.03, 0.03, 0.05))
        tree(c, x: pw * 0.93, y: ph * 0.30, len: 230, angle: .pi / 2 + 0.1, width: 26, color: rgb(0.05, 0.05, 0.08))
    }
    let grave = layer(blur: 1.5) { c in
        // mound of fresh earth
        blob(c, [(pw * 0.40, ph * 0.265), (pw * 0.46, ph * 0.315), (pw * 0.55, ph * 0.325), (pw * 0.64, ph * 0.30), (pw * 0.68, ph * 0.262), (pw * 0.54, ph * 0.245)], rgb(0.13, 0.11, 0.11))
        // snow dusting on the mound
        blob(c, [(pw * 0.47, ph * 0.312), (pw * 0.55, ph * 0.324), (pw * 0.62, ph * 0.303), (pw * 0.55, ph * 0.30)], rgb(0.50, 0.54, 0.62, 0.55))
        // wooden marker: a plain board cross, slightly leaning
        c.saveGState(); c.translateBy(x: pw * 0.455, y: ph * 0.30); c.rotate(by: 0.05)
        c.setFillColor(rgb(0.06, 0.05, 0.05)); c.fill(CGRect(x: -15, y: -20, width: 30, height: 330)); c.fill(CGRect(x: -85, y: 190, width: 170, height: 28))
        c.setFillColor(rgb(0.62, 0.66, 0.74, 0.7)); c.fill(CGRect(x: -85, y: 216, width: 170, height: 7)); c.fill(CGRect(x: -15, y: 308, width: 30, height: 6))
        c.restoreGState()
        // shadow of the marker on the snow
        poly(c, [(pw * 0.452, ph * 0.29), (pw * 0.30, ph * 0.20), (pw * 0.31, ph * 0.19), (pw * 0.462, ph * 0.288)], rgb(0.10, 0.12, 0.18, 0.5))
    }
    let flakes = layer(blur: 1.3) { c in
        for _ in 0..<420 { let r = 1.5 + rnd() * 3.2; ellipse(c, rnd() * pw, rnd() * ph, r, r, rgb(0.9, 0.92, 0.96, 0.25 + rnd() * 0.5)) }
    }
    let haze = layer(blur: 60) { c in vgrad(c, CGRect(x: 0, y: ph * 0.36, width: pw, height: ph * 0.26), [(0, rgb(0.6, 0.64, 0.72, 0)), (0.5, rgb(0.6, 0.64, 0.72, 0.38)), (1, rgb(0.6, 0.64, 0.72, 0))]) }
    save(stack([sky, moon, farHill, farTrees, haze, snow, grave, nearTree, flakes]), out + "/p03_grave_snow.jpg")

    // ---------- p16 ghost at the bedside ----------
    seed = 11
    let room = layer { c in
        vgrad(c, canvas, [(0, rgb(0.035, 0.045, 0.07)), (1, rgb(0.015, 0.018, 0.03))])
        // floor boards
        vgrad(c, CGRect(x: 0, y: 0, width: pw, height: ph * 0.26), [(0, rgb(0.05, 0.055, 0.075)), (1, rgb(0.02, 0.022, 0.035))])
        c.setStrokeColor(rgb(0, 0, 0, 0.5)); c.setLineWidth(3)
        for i in 0..<14 { let x = pw * CGFloat(i) / 13; c.beginPath(); c.move(to: CGPoint(x: pw / 2 + (x - pw / 2) * 0.55, y: ph * 0.26)); c.addLine(to: CGPoint(x: pw / 2 + (x - pw / 2) * 1.6, y: 0)); c.strokePath() }
    }
    let window = layer(blur: 5) { c in
        let r = CGRect(x: pw * 0.07, y: ph * 0.44, width: pw * 0.115, height: ph * 0.36)
        vgrad(c, r, [(0, rgb(0.30, 0.38, 0.52)), (1, rgb(0.16, 0.21, 0.32))])
        c.setFillColor(rgb(0.02, 0.02, 0.03)); c.fill(CGRect(x: r.midX - 6, y: r.minY, width: 12, height: r.height)); c.fill(CGRect(x: r.minX, y: r.midY - 6, width: r.width, height: 12))
    }
    let moonSpill = layer(blur: 70) { c in
        poly(c, [(pw * 0.07, ph * 0.44), (pw * 0.185, ph * 0.44), (pw * 0.50, ph * 0.02), (pw * 0.24, ph * 0.02)], rgb(0.28, 0.36, 0.52, 0.30))
    }
    let bed = layer(blur: 2) { c in
        let dark = rgb(0.012, 0.014, 0.022)
        c.setFillColor(dark)
        c.fill(CGRect(x: pw * 0.60, y: ph * 0.10, width: pw * 0.36, height: ph * 0.17))            // frame
        c.fill(CGRect(x: pw * 0.93, y: ph * 0.10, width: pw * 0.022, height: ph * 0.50))           // head post
        c.fill(CGRect(x: pw * 0.60, y: ph * 0.10, width: pw * 0.018, height: ph * 0.26))           // foot post
        blob(c, [(pw * 0.61, ph * 0.26), (pw * 0.70, ph * 0.31), (pw * 0.80, ph * 0.33), (pw * 0.90, ph * 0.31), (pw * 0.94, ph * 0.27), (pw * 0.94, ph * 0.20), (pw * 0.61, ph * 0.20)], rgb(0.07, 0.085, 0.12))   // quilt
        // mother sitting up, seen from behind-left
        blob(c, [(pw * 0.80, ph * 0.30), (pw * 0.795, ph * 0.42), (pw * 0.815, ph * 0.475), (pw * 0.86, ph * 0.48), (pw * 0.885, ph * 0.43), (pw * 0.89, ph * 0.30)], dark)
        ellipse(c, pw * 0.838, ph * 0.525, 36, 44, dark); ellipse(c, pw * 0.852, ph * 0.565, 22, 19, dark)
    }
    let rim = layer(blur: 6) { c in      // cold light catching the mother's edge and the quilt
        c.setStrokeColor(rgb(0.45, 0.60, 0.85, 0.55)); c.setLineWidth(5)
        c.beginPath(); c.addArc(center: CGPoint(x: pw * 0.838, y: ph * 0.525), radius: 40, startAngle: 2.2, endAngle: 3.9, clockwise: false); c.strokePath()
        c.beginPath(); c.move(to: CGPoint(x: pw * 0.798, y: ph * 0.42)); c.addLine(to: CGPoint(x: pw * 0.80, y: ph * 0.31)); c.strokePath()
        c.setStrokeColor(rgb(0.35, 0.48, 0.70, 0.35)); c.beginPath(); c.move(to: CGPoint(x: pw * 0.62, y: ph * 0.265)); c.addQuadCurve(to: CGPoint(x: pw * 0.79, y: ph * 0.325), control: CGPoint(x: pw * 0.70, y: ph * 0.32)); c.strokePath()
    }
    let aura = layer(blur: 120) { c in glow(c, CGPoint(x: pw * 0.44, y: ph * 0.50), 520, rgb(0.40, 0.58, 0.90, 0.55)) }
    let ghostSoft = layer(blur: 26, alpha: 0.75) { c in woman(c, x: pw * 0.44, y: ph * 0.13, h: ph * 0.66, color: rgb(0.72, 0.84, 1.0), facing: 1) }
    let ghostCore = layer(blur: 7, alpha: 0.80) { c in woman(c, x: pw * 0.44, y: ph * 0.13, h: ph * 0.66, color: rgb(0.86, 0.93, 1.0), facing: 1) }
    // the figure dissolves toward the floor and has dark hollows for a face
    let fade = layer(blur: 60) { c in vgrad(c, CGRect(x: pw * 0.28, y: 0, width: pw * 0.32, height: ph * 0.40), [(0, rgb(0.02, 0.025, 0.04, 0)), (1, rgb(0.02, 0.025, 0.04, 0.96))]) }
    let face = layer(blur: 7) { c in
        ellipse(c, pw * 0.4405, ph * 0.737, 7, 5, rgb(0.05, 0.07, 0.12, 0.75)); ellipse(c, pw * 0.4575, ph * 0.737, 7, 5, rgb(0.05, 0.07, 0.12, 0.75))
    }
    var img = stack([room, window, moonSpill, aura])
    img = screen(ghostSoft, img); img = screen(ghostCore, img)
    img = face.composited(over: img); img = fade.composited(over: img)
    img = rim.composited(over: bed.composited(over: img))
    save(img, out + "/p16_ghost.jpg")
} }
