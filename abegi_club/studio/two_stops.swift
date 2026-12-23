// 3D animation for "01 Two Stops Apart" (shots 1-3), built with SceneKit.
// Build:  swiftc -O two_stops.swift -o two_stops
// Stills: ./two_stops stills <out_dir> <t1> <t2> ...
// Video:  ./two_stops video <out.mp4> <start_s> <end_s>

import SceneKit
import AVFoundation
import AppKit

setbuf(stdout, nil)
let W = 1080, H = 1920, FPS = 30

// ---------- helpers ----------
func C(_ hex: Int, _ a: Double = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: CGFloat(a))
}
func V(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 { SCNVector3(CGFloat(x), CGFloat(y), CGFloat(z)) }
func M(_ hex: Int, rough: Double = 0.85, emit: Int? = nil, alpha: Double = 1, constant: Bool = false) -> SCNMaterial {
    let m = SCNMaterial()
    m.lightingModel = constant ? .constant : .physicallyBased
    m.diffuse.contents = C(hex)
    m.roughness.contents = NSNumber(value: rough)
    m.metalness.contents = NSNumber(value: 0.0)
    if let e = emit { m.emission.contents = C(e) }
    if alpha < 1 { m.transparency = CGFloat(alpha); m.writesToDepthBuffer = false }
    return m
}
func sphere(_ r: Double) -> SCNSphere { let g = SCNSphere(radius: CGFloat(r)); g.segmentCount = 36; return g }
func capsule(_ r: Double, _ h: Double) -> SCNCapsule { SCNCapsule(capRadius: CGFloat(r), height: CGFloat(h)) }
func cyl(_ r: Double, _ h: Double) -> SCNCylinder { SCNCylinder(radius: CGFloat(r), height: CGFloat(h)) }
func box(_ w: Double, _ h: Double, _ l: Double, _ ch: Double = 0) -> SCNBox {
    SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(l), chamferRadius: CGFloat(ch))
}
func cone(_ top: Double, _ bottom: Double, _ h: Double) -> SCNCone {
    SCNCone(topRadius: CGFloat(top), bottomRadius: CGFloat(bottom), height: CGFloat(h))
}
func torus(_ ring: Double, _ pipe: Double) -> SCNTorus { SCNTorus(ringRadius: CGFloat(ring), pipeRadius: CGFloat(pipe)) }

@discardableResult
func add(_ parent: SCNNode, _ g: SCNGeometry? = nil, _ m: SCNMaterial? = nil,
         at p: (Double, Double, Double) = (0, 0, 0), rot r: (Double, Double, Double) = (0, 0, 0),
         scale s: (Double, Double, Double) = (1, 1, 1)) -> SCNNode {
    let n = SCNNode()
    if let g = g { if let m = m { g.materials = [m] }; n.geometry = g }
    n.position = V(p.0, p.1, p.2); n.eulerAngles = V(r.0, r.1, r.2); n.scale = V(s.0, s.1, s.2)
    parent.addChildNode(n)
    return n
}
func image(_ w: Int, _ h: Int, _ draw: (CGContext) -> Void) -> CGImage {
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(ctx); return ctx.makeImage()!
}
func gradient(_ top: Int, _ bottom: Int) -> CGImage {
    image(8, 256) { ctx in
        let g = CGGradient(colorsSpace: nil, colors: [C(bottom).cgColor, C(top).cgColor] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 256), options: [])
    }
}
func ss(_ a: Double, _ b: Double, _ t: Double) -> Double {
    let u = max(0, min(1, (t - a) / (b - a))); return u * u * (3 - 2 * u)
}
func lerp(_ a: Double, _ b: Double, _ u: Double) -> Double { a + (b - a) * u }
struct RNG { var s: UInt64
    mutating func next() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double((s >> 33) & 0xFFFFFF) / Double(0xFFFFFF) }
    mutating func r(_ a: Double, _ b: Double) -> Double { a + (b - a) * next() }
}
var rng = RNG(s: 42)

// ---------- scene ----------
let scene = SCNScene()
let root = scene.rootNode
let skyRain = gradient(0x7f8da0, 0xbcc6d0), skyAutumn = gradient(0x8d97a6, 0xcfc9c4), skySnow = gradient(0xaab4c0, 0xdfe5ea)
scene.lightingEnvironment.contents = gradient(0xb8c4d2, 0x6f7a88)
scene.lightingEnvironment.intensity = 1.1
scene.fogStartDistance = 14; scene.fogEndDistance = 95; scene.fogDensityExponent = 1.5

// lights
let sun = SCNLight(); sun.type = .directional; sun.intensity = 900; sun.color = C(0xdfe8f5)
sun.castsShadow = true; sun.shadowRadius = 5; sun.shadowSampleCount = 16; sun.shadowMapSize = CGSize(width: 4096, height: 4096)
sun.shadowColor = C(0x1b2430, 0.45); sun.orthographicScale = 14; sun.zNear = 1; sun.zFar = 60
let sunNode = SCNNode(); sunNode.light = sun; sunNode.position = V(-4, 14, 10); sunNode.eulerAngles = V(-1.05, -0.45, 0)
root.addChildNode(sunNode)
let amb = SCNLight(); amb.type = .ambient; amb.intensity = 260; amb.color = C(0xc5d2e2)
let ambNode = SCNNode(); ambNode.light = amb; root.addChildNode(ambNode)

// ground
let floorGeo = SCNFloor(); floorGeo.reflectivity = 0.35; floorGeo.reflectionFalloffEnd = 12
let floorMat = M(0x47525e, rough: 0.5); floorGeo.materials = [floorMat]
let floorNode = SCNNode(geometry: floorGeo); root.addChildNode(floorNode)

let concrete = 0x7c8895, edgeCol = 0xaab4bf, dark = 0x343d48
// platforms A (man) and B (opposite)
add(root, box(6.6, 0.2, 80, 0.02), M(concrete, rough: 0.6), at: (-2.7, 0.1, -28))
add(root, box(0.28, 0.205, 80), M(edgeCol, rough: 0.6), at: (0.46, 0.1, -28))
add(root, box(6.6, 0.2, 80, 0.02), M(concrete, rough: 0.6), at: (9.8, 0.1, -28))
add(root, box(0.28, 0.205, 80), M(edgeCol, rough: 0.6), at: (6.64, 0.1, -28))
// rails
for cx in [1.95, 5.15] { for dx in [-0.72, 0.72] {
    add(root, box(0.07, 0.05, 220), M(0x9aa5b0, rough: 0.25), at: (cx + dx, 0.025, -60))
} }
// overhead wires and poles
for cx in [1.95, 5.15] { add(root, cyl(0.012, 220), M(0x2b333c), at: (cx, 5.3, -60), rot: (Double.pi / 2, 0, 0)) }
for z in stride(from: -8.0, through: -80.0, by: -18.0) {
    add(root, cyl(0.07, 5.6), M(dark), at: (3.55, 2.8, z))
    add(root, cyl(0.03, 3.6), M(dark), at: (3.55, 5.45, z), rot: (0, 0, Double.pi / 2))
}

// shelter + bench
func shelter(_ x0: Double, flip: Double) -> SCNNode {
    let s = SCNNode(); s.position = V(x0, 0.2, -1.7); s.scale = V(flip, 1, 1); root.addChildNode(s)
    let frame = M(0x39434e, rough: 0.5)
    for z in [-3.0, 0.5] { for x in [-1.75, 0.05] { add(s, box(0.07, 2.5, 0.07), frame, at: (x, 1.25, z)) } }
    add(s, box(2.15, 0.14, 3.9, 0.05), frame, at: (-0.85, 2.57, -1.25))
    add(s, box(0.03, 1.9, 3.4), M(0x93a7b8, rough: 0.3, alpha: 0.12), at: (-1.75, 1.3, -1.25))
    add(s, box(1.7, 0.03, 0.2), M(0xc9d0d8, emit: 0x9aa3ad), at: (-0.85, 2.48, -1.25))
    let l = SCNLight(); l.type = .omni; l.intensity = 45; l.color = C(0xeaf1ff); l.attenuationEndDistance = 5
    let ln = SCNNode(); ln.light = l; ln.position = V(-0.85, 2.3, -1.25); s.addChildNode(ln)
    // bench
    let wood = M(0x9a6a42, rough: 0.7)
    for i in 0..<4 { add(s, box(0.1, 0.035, 1.9, 0.01), wood, at: (-1.5 + Double(i) * 0.13, 0.48, -1.5)) }
    for i in 0..<3 { add(s, box(0.035, 0.1, 1.9, 0.01), wood, at: (-1.6, 0.62 + Double(i) * 0.13, -1.5)) }
    for z in [-2.3, -0.7] { add(s, box(0.5, 0.46, 0.05), frame, at: (-1.32, 0.24, z)) }
    return s
}
let shelterA = shelter(0.0, flip: 1)
let shelterB = shelter(7.1, flip: -1)

// buildings
func windowTex(_ wall: Int, _ win: Int, _ lit: Int) -> CGImage {
    image(256, 256) { ctx in
        ctx.setFillColor(C(wall).cgColor); ctx.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
        var r = RNG(s: UInt64(wall))
        for i in 0..<4 { for j in 0..<4 {
            ctx.setFillColor(C(r.next() < 0.18 ? lit : win).cgColor)
            ctx.fill(CGRect(x: 14 + i * 64, y: 12 + j * 64, width: 34, height: 42))
        } }
    }
}
let walls = [0x8e9aa8, 0x99a4b1, 0x848f9d, 0xa3adb9]
func building(_ x: Double, _ z: Double, _ w: Double, _ h: Double, _ len: Double, _ k: Int) {
    let m = M(walls[k % 4], rough: 0.9)
    m.diffuse.contents = windowTex(walls[k % 4], 0x6f7d8c, 0xdfe6ee)
    m.diffuse.wrapS = .repeat; m.diffuse.wrapT = .repeat
    m.diffuse.contentsTransform = SCNMatrix4MakeScale(CGFloat(len / 6), CGFloat(h / 7), 1)
    add(root, box(w, h, len), m, at: (x, h / 2, z))
    add(root, box(w + 0.3, 0.4, len + 0.3), M(0x6a7583), at: (x, h + 0.2, z))
}
var zb = 6.0; var k = 0
while zb > -110 {
    let len = rng.r(9, 14)
    building(-11.5, zb - len / 2, 10, rng.r(13, 21), len, k)
    building(18.5, zb - len / 2, 10, rng.r(13, 21), len, k + 2)
    zb -= len + 0.6; k += 1
}
// street lamps and bare trees
for z in stride(from: -9.0, through: -75.0, by: -13.0) { for x in [-3.6, 10.7] {
    add(root, cyl(0.05, 4.4), M(dark), at: (x, 2.4, z))
    add(root, sphere(0.16), M(0xffffff, emit: 0xeef3ff), at: (x, 4.65, z))
    let tx = x < 0 ? x - 1.2 : x + 1.2
    let tree = add(root, cyl(0.11, 3.2), M(0x4b4f55), at: (tx, 1.8, z + 5))
    for _ in 0..<7 {
        add(tree, cyl(0.035, rng.r(1.2, 2.2)), M(0x4b4f55), at: (rng.r(-0.3, 0.3), rng.r(1.4, 2.4), rng.r(-0.3, 0.3)),
            rot: (rng.r(-0.9, 0.9), 0, rng.r(-0.9, 0.9)))
    }
} }

// snow covers (winter only)
let snowCover = SCNNode(); root.addChildNode(snowCover)
let snowM = M(0xf1f5f9, rough: 0.95)
add(snowCover, box(6.6, 0.05, 80, 0.02), snowM, at: (-2.7, 0.215, -28))
add(snowCover, box(6.6, 0.05, 80, 0.02), snowM, at: (9.8, 0.215, -28))
add(snowCover, box(2.2, 0.09, 3.95, 0.04), snowM, at: (-0.85, 2.87, -2.95))
add(snowCover, box(2.2, 0.09, 3.95, 0.04), snowM, at: (7.95, 2.87, -2.95))
add(snowCover, box(0.5, 0.05, 1.9, 0.02), snowM, at: (-1.31, 0.725, -3.2))

// ---------- tram ----------
let tram = SCNNode(); root.addChildNode(tram)
let tramLen = 16.0
do {
    let body = 0x6f8094
    add(tram, box(2.3, 2.55, tramLen, 0.28), M(body, rough: 0.35), at: (0, 1.72, 0))
    add(tram, box(2.34, 0.42, tramLen - 0.5, 0.05), M(0x2a323b, rough: 0.5), at: (0, 0.5, 0))
    add(tram, box(1.5, 0.1, tramLen - 2, 0.04), M(0x49566370 & 0xffffff, rough: 0.5), at: (0, 3.03, 0))
    let tex = image(2048, 128) { ctx in
        ctx.setFillColor(C(0x1f262e).cgColor); ctx.fill(CGRect(x: 0, y: 0, width: 2048, height: 128))
        let g = CGGradient(colorsSpace: nil, colors: [C(0xb9b4a8).cgColor, C(0xefeadf).cgColor] as CFArray, locations: [0, 1])!
        func pane(_ r: CGRect, seats: Bool) {
            ctx.saveGState(); ctx.clip(to: r)
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: r.minY), end: CGPoint(x: 0, y: r.maxY), options: [])
            if seats {
                ctx.setFillColor(C(0x596573).cgColor)
                for k in 0..<2 { ctx.fill(CGRect(x: r.minX + 14 + CGFloat(k) * 66, y: r.minY, width: 44, height: 30)) }
                ctx.setFillColor(C(0x8a949f).cgColor); ctx.fill(CGRect(x: r.midX - 2, y: r.minY, width: 4, height: r.height))
            }
            ctx.restoreGState()
        }
        for i in 0..<12 {
            let x = CGFloat(40 + i * 166)
            if i % 4 == 2 { pane(CGRect(x: x + 10, y: 4, width: 54, height: 120), seats: false); pane(CGRect(x: x + 76, y: 4, width: 54, height: 120), seats: false) }
            else { pane(CGRect(x: x, y: 30, width: 140, height: 88), seats: true) }
        }
    }
    add(tram, box(2.335, 0.1, tramLen - 0.7, 0.02), M(0xd5dce3, rough: 0.4), at: (0, 1.5, 0))
    let band = box(2.33, 1.0, tramLen - 1.2, 0.03)
    let side = SCNMaterial(); side.lightingModel = .physicallyBased; side.diffuse.contents = tex; side.emission.contents = tex
    side.emission.intensity = 0.55; side.roughness.contents = NSNumber(value: 0.2)
    let d = M(0x242c35, rough: 0.3)
    band.materials = [d, side, d, side, d, d]
    add(tram, band, nil, at: (0, 2.15, 0))
    // front (faces +z, toward camera)
    add(tram, box(1.95, 1.05, 0.06, 0.05), M(0x1c232b, rough: 0.1), at: (0, 2.2, tramLen / 2 + 0.005))
    for x in [-0.78, 0.78] { add(tram, sphere(0.12), M(0xffffff, emit: 0xffffff), at: (x, 0.95, tramLen / 2), scale: (1, 1, 0.4)) }
    let hl = SCNLight(); hl.type = .omni; hl.intensity = 90; hl.color = C(0xf4f7ff); hl.attenuationEndDistance = 14
    let hn = SCNNode(); hn.light = hl; hn.position = V(0, 1.0, tramLen / 2 + 1.2); tram.addChildNode(hn)
    // pantograph
    add(tram, box(0.05, 1.3, 0.05), M(0x232a32), at: (0, 3.7, -1.0), rot: (0.5, 0, 0))
    add(tram, box(1.3, 0.05, 0.08), M(0x232a32), at: (0, 4.28, -1.3))
    // inside light spill
    let il = SCNLight(); il.type = .omni; il.intensity = 30; il.color = C(0xfff4e2); il.attenuationEndDistance = 5
    let iln = SCNNode(); iln.light = il; iln.position = V(-1.6, 2.1, 5.5); tram.addChildNode(iln)
}
let tramX = 1.95

// ---------- the man ----------
let skin = M(0xe2ad86, rough: 0.6), skinDark = M(0xcf9772, rough: 0.6)
let coat = M(0x46566a, rough: 0.9), coatDark = M(0x3a4859, rough: 0.9)
let man = SCNNode(); man.position = V(-0.25, 0.2, 0.2); man.eulerAngles = V(0, 0.5, 0); root.addChildNode(man)
// legs and boots
for x in [-0.085, 0.085] {
    add(man, capsule(0.052, 0.98), M(0x30363f, rough: 0.9), at: (x, 0.55, 0))
    add(man, box(0.11, 0.1, 0.27, 0.04), M(0x6b4a33, rough: 0.5), at: (x, 0.05, 0.04))
    add(man, cyl(0.058, 0.1), M(0x6b4a33, rough: 0.5), at: (x, 0.13, 0))
}
let torso = add(man, at: (0, 0.55, 0))   // pivot at hips
add(torso, cone(0.165, 0.26, 1.0), coat, at: (0, 0.5, 0), scale: (1, 1, 0.62))
add(torso, capsule(0.085, 0.47), coat, at: (0, 0.965, 0), rot: (0, 0, Double.pi / 2), scale: (1, 1, 0.8))
add(torso, box(0.012, 0.8, 0.012), coatDark, at: (0, 0.42, 0.146), rot: (0.058, 0, 0))
add(torso, box(0.09, 0.2, 0.02, 0.008), coatDark, at: (-0.055, 0.9, 0.118), rot: (0.1, 0, 0.42))
add(torso, box(0.09, 0.2, 0.02, 0.008), coatDark, at: (0.055, 0.9, 0.118), rot: (0.1, 0, -0.42))
for y in [0.42, 0.62] { add(torso, sphere(0.014), coatDark, at: (0.07, y, 0.14)) }
add(torso, cyl(0.052, 0.08), M(0x2b3038, rough: 0.9), at: (0, 1.03, 0))
// scarf
let scarfM = M(0xc9d0d7, rough: 1.0)
add(torso, torus(0.078, 0.052), scarfM, at: (0, 1.05, 0.005), scale: (1, 1.15, 1))
let scarfTail = add(torso, at: (0.055, 1.02, 0.12))
add(scarfTail, sphere(0.05), scarfM, at: (0, -0.03, 0.0), scale: (1, 0.8, 0.6))   // small knot
// head (pivot at neck)
let neck = add(torso, at: (0, 1.09, 0))
add(neck, cyl(0.038, 0.1), skin, at: (0, 0.02, 0))
let hc = (0.0, 0.135, 0.012)   // head centre in neck space
add(neck, sphere(0.115), skin, at: hc, scale: (0.9, 1.12, 0.97))
for x in [-0.104, 0.104] { add(neck, sphere(0.024), skinDark, at: (x, hc.1 - 0.005, hc.2), scale: (0.5, 1, 0.8)) }
var eyes: [SCNNode] = []
for x in [-0.04, 0.04] {
    eyes.append(add(neck, sphere(0.017), M(0x2a1d16, rough: 0.2), at: (x, hc.1 + 0.012, hc.2 + 0.1), scale: (1, 0.6, 0.45)))
    add(neck, torus(0.033, 0.0045), M(0x15181c, rough: 0.3), at: (x, hc.1 + 0.012, hc.2 + 0.113), rot: (Double.pi / 2, 0, 0))
    let s: Double = x < 0 ? -1 : 1
    add(neck, box(0.046, 0.011, 0.008, 0.003), M(0x4a3122), at: (x, hc.1 + 0.062, hc.2 + 0.102), rot: (0, 0, -0.28 * s))
}
add(neck, cyl(0.004, 0.02), M(0x15181c), at: (0, hc.1 + 0.014, hc.2 + 0.114), rot: (0, 0, Double.pi / 2))
add(neck, capsule(0.013, 0.06), skinDark, at: (0, hc.1 - 0.012, hc.2 + 0.112), rot: (-0.45, 0, 0))
add(neck, box(0.04, 0.008, 0.006, 0.003), M(0x8f5a4a), at: (0, hc.1 - 0.066, hc.2 + 0.094))
// curly hair
let hairM = M(0x4f3525, rough: 1.0)
let snowHair = SCNNode(); neck.addChildNode(snowHair)
for i in 0..<70 {
    let y = 1 - 2 * (Double(i) + 0.5) / 70, rr = sqrt(1 - y * y), phi = Double(i) * 2.39996
    let dx = rr * cos(phi), dz = rr * sin(phi)
    if y < -0.2 { continue }
    if dz > 0.42 && y < 0.62 { continue }           // keep the face free
    let r = rng.r(0.038, 0.05)
    let p = (hc.0 + dx * 0.108, hc.1 + y * 0.132 + 0.004, hc.2 + dz * 0.113)
    add(neck, sphere(r), hairM, at: p)
    if y > 0.72 { add(snowHair, sphere(r * 0.75), snowM, at: (p.0, p.1 + 0.03, p.2), scale: (1, 0.55, 1)) }
}
let snowBody = SCNNode(); torso.addChildNode(snowBody)
for x in [-0.19, 0.19] { add(snowBody, sphere(0.06), snowM, at: (x, 1.03, 0), scale: (1.0, 0.22, 0.8)) }
// arms: shoulder -> upper arm -> elbow -> forearm -> hand
func arm(_ x: Double) -> (SCNNode, SCNNode, SCNNode, SCNNode) {
    let sh = add(torso, at: (x, 0.955, 0))
    let tw = add(sh)
    add(tw, capsule(0.05, 0.4), coat, at: (0, -0.16, 0))
    let el = add(tw, at: (0, -0.33, 0))
    add(el, capsule(0.047, 0.38), coat, at: (0, -0.15, 0))
    let hand = add(el, sphere(0.037), skin, at: (0, -0.345, 0))
    return (sh, tw, el, hand)
}
let (rSh, rTw, rEl, rHand) = arm(-0.2)     // his right arm: holds the flower (near the camera)
let (lSh, lTw, lEl, _) = arm(0.2)          // his left arm: wristwatch
add(lEl, torus(0.047, 0.011), M(0x1d2228, rough: 0.3), at: (0, -0.285, 0))
add(lEl, cyl(0.026, 0.012), M(0xe8edf2, rough: 0.2), at: (0, -0.285, 0.05), rot: (Double.pi / 2, 0, 0))
// flower (kept upright in world space, follows the right hand)
let flower = SCNNode(); root.addChildNode(flower)
add(flower, cyl(0.006, 0.3), M(0x4f6f55), at: (0, 0.1, 0))
add(flower, sphere(0.03), M(0x4f6f55), at: (0.03, 0.08, 0), scale: (1.3, 0.25, 0.6))
let bloom = add(flower, at: (0, 0.26, 0), rot: (0.9, 0, 0))
let petalM = M(0xf4c61c, rough: 0.6, emit: 0x3a2c00)
for i in 0..<10 {
    let a = Double(i) / 10 * 2 * Double.pi
    add(bloom, sphere(0.03), petalM, at: (cos(a) * 0.045, 0, sin(a) * 0.045), rot: (0, -a, 0), scale: (1.25, 0.22, 0.6))
}
add(bloom, sphere(0.024), M(0xc8860d, rough: 0.8), at: (0, 0.006, 0), scale: (1, 0.5, 1))
// breath (winter)
let breath = add(root, sphere(1.0), M(0xffffff, rough: 1, alpha: 0.2, constant: true))
breath.isHidden = true

// ---------- weather ----------
let rain = SCNNode(), leaves = SCNNode(), groundLeaves = SCNNode(), snow = SCNNode()
for n in [rain, leaves, groundLeaves, snow] { root.addChildNode(n) }
struct P { var x, y, z, a, b: Double }
var rainP: [P] = [], leafP: [P] = [], snowP: [P] = []
let streak = capsule(0.005, 0.42); streak.materials = [M(0xe6eef6, alpha: 0.33, constant: true)]
for _ in 0..<420 {
    rainP.append(P(x: rng.r(-4, 5), y: rng.r(0, 7), z: rng.r(-14, 4.2), a: rng.r(8.5, 10.5), b: 0))
    add(rain, streak)
}
let leafCols = [0x9a5a2b, 0xb06a2f, 0x7d4a25, 0xa9783f]
for i in 0..<110 {
    leafP.append(P(x: rng.r(-3, 3), y: rng.r(0.3, 3.4), z: rng.r(-6, 3.4), a: rng.r(0, 6.28), b: rng.r(0.7, 1.5)))
    let g = SCNPlane(width: 0.15, height: 0.095); let m = M(leafCols[i % 4], rough: 0.9); m.isDoubleSided = true
    g.cornerRadius = 0.03; add(leaves, g, m)
}
for i in 0..<260 {
    let g = SCNPlane(width: 0.15, height: 0.095); let m = M(leafCols[i % 4], rough: 0.9); m.isDoubleSided = true; g.cornerRadius = 0.03
    let x = rng.r(-3.2, 4), z = rng.r(-11, 4.5)
    let y = (x < 0.6 || x > 6.5) ? 0.206 : 0.006
    add(groundLeaves, g, m, at: (x, y, z), rot: (-Double.pi / 2, rng.r(0, 6.28), 0))
}
let flake = sphere(0.013); flake.segmentCount = 8; flake.materials = [M(0xffffff, constant: true)]
for _ in 0..<520 {
    snowP.append(P(x: rng.r(-4, 5.5), y: rng.r(0, 6), z: rng.r(-14, 2.8), a: rng.r(0.7, 1.2), b: rng.r(0, 6.28)))
    add(snow, flake)
}

// ---------- camera ----------
let cam = SCNCamera()
cam.fieldOfView = 42; cam.projectionDirection = .vertical; cam.zNear = 0.1; cam.zFar = 300
cam.wantsHDR = true; cam.wantsExposureAdaptation = false; cam.exposureOffset = -0.35; cam.bloomIntensity = 0.3; cam.bloomThreshold = 1.0; cam.bloomBlurRadius = 10
cam.vignettingIntensity = 0.55; cam.vignettingPower = 1.2
cam.wantsDepthOfField = true; cam.fStop = 1.1; cam.apertureBladeCount = 7; cam.focalBlurSampleCount = 32
cam.screenSpaceAmbientOcclusionIntensity = 0.9; cam.screenSpaceAmbientOcclusionRadius = 0.35
cam.saturation = 1.05; cam.contrast = 0.08
let camNode = SCNNode(); camNode.camera = cam; root.addChildNode(camNode)
let fade = add(camNode, SCNPlane(width: 2, height: 2), nil, at: (0, 0, -0.2))
let fadeM = M(0xc3ccd6, constant: true); fadeM.readsFromDepthBuffer = false; fadeM.writesToDepthBuffer = false
fade.geometry!.materials = [fadeM]; fade.renderingOrder = 1000

// ---------- timeline ----------
func tramZ(_ t: Double) -> Double {
    func arrive(_ a: Double, _ b: Double) -> Double { let u = max(0, min(1, (t - a) / (b - a))); return -95 + 89 * (1 - pow(1 - u, 2.6)) }
    func leave(_ a: Double, _ b: Double) -> Double { let u = max(0, (t - a) / (b - a)); return -6 + 34 * u * u }
    if t < 4.0 { return t < 2.7 ? arrive(0.9, 2.7) : (t < 3.2 ? -6 : leave(3.2, 4.0)) }
    if t < 7.0 { return t < 5.2 ? arrive(4.1, 5.2) : (t < 5.7 ? -6 : leave(5.7, 6.8)) }
    return t < 7.5 ? -6 : leave(7.5, 8.6)
}

func apply(_ t: Double) {
    let season = t < 4 ? 0 : (t < 7 ? 1 : 2)
    // world look
    scene.background.contents = [skyRain, skyAutumn, skySnow][season]
    let fogC = [0xbcc6d0, 0xcfc9c4, 0xdfe5ea][season]
    scene.fogColor = C(fogC); fadeM.diffuse.contents = C(fogC)
    floorMat.diffuse.contents = C([0x47525e, 0x59626c, 0xe9eef3][season])
    floorGeo.reflectivity = CGFloat([0.38, 0.12, 0.03][season])
    sun.intensity = CGFloat([800, 1000, 900][season]); sun.color = C([0xdfe8f5, 0xfbeedd, 0xeef3fa][season])
    amb.intensity = CGFloat([260, 300, 420][season])
    rain.isHidden = season != 0; leaves.isHidden = season != 1; groundLeaves.isHidden = season != 1
    snow.isHidden = season != 2; snowCover.isHidden = season != 2; snowHair.isHidden = season != 2; snowBody.isHidden = season != 2
    let fa = max(0, 1 - abs(t - 4) / 0.22, 1 - abs(t - 7) / 0.22)
    fade.isHidden = fa <= 0; fadeM.transparency = CGFloat(min(1, fa))

    // weather
    for (i, n) in rain.childNodes.enumerated() {
        let p = rainP[i]; let y = 7 - (p.y + p.a * t).truncatingRemainder(dividingBy: 7)
        n.position = V(p.x - (7 - y) * 0.06, y, p.z); n.eulerAngles = V(0, 0, -0.06)
    }
    for (i, n) in leaves.childNodes.enumerated() {
        let p = leafP[i]; let tt = t - 4
        var x = p.x + 2.6 * p.b * tt; x = -3 + (x + 3).truncatingRemainder(dividingBy: 6)
        let y = max(0.25, p.y - 0.35 * tt + 0.25 * sin(tt * 2.1 + p.a))
        n.position = V(x, y, p.z + 0.5 * tt); n.eulerAngles = V(tt * 3.1 * p.b + p.a, tt * 2.3 + p.a, p.a)
    }
    for (i, n) in snow.childNodes.enumerated() {
        let p = snowP[i]; let y = 6 - (p.y + p.a * t).truncatingRemainder(dividingBy: 6)
        n.position = V(p.x + 0.18 * sin(t * 1.3 + p.b), y, p.z + 0.1 * cos(t * 0.9 + p.b))
    }

    // tram
    tram.position = V(tramX, 0, tramZ(t))

    // the man
    var watch = 0.0, headX = 0.0, headY = 0.0, lean = 0.0, lift = 0.0
    if season == 0 {
        watch = ss(0.3, 0.8, t) - ss(1.4, 1.8, t)
        headX = 0.45 * watch + 0.34 * ss(3.2, 3.8, t)
        headY = 0.12 * watch + 1.1 * (ss(1.5, 2.0, t) - ss(2.1, 2.9, t)) + 0.2 * ss(2.1, 2.9, t) - 0.4 * ss(3.2, 3.8, t)
    } else if season == 1 {
        lean = 0.05
        headY = 0.9 * (1 - ss(4.5, 5.3, t)) + 0.2 * ss(4.5, 5.3, t) - 0.45 * ss(5.8, 6.4, t)
        headX = 0.1 + 0.3 * ss(5.8, 6.4, t)
    } else {
        lean = 0.085
        headY = 0.25 * (1 - ss(7.6, 8.3, t)) - 0.2
        headX = 0.3 + 0.25 * ss(7.6, 8.4, t)
        lift = ss(8.6, 9.5, t)
    }
    let br = sin(t * 2 * Double.pi / 3.4)
    torso.eulerAngles = V(lean + 0.004 * br, 0, 0)
    torso.scale = V(1, 1 + 0.006 * br, 1)
    neck.eulerAngles = V(headX + 0.01 * br, headY, 0)
    scarfTail.eulerAngles = V(0, 0, 0.05 * sin(t * 1.7) + (season == 1 ? 0.12 : 0))
    // right arm with the flower
    rSh.eulerAngles = V(-0.32 - 0.08 * lift, 0, 0); rTw.eulerAngles = V(0, 0.3, 0)
    rEl.eulerAngles = V(-1.35 - 0.25 * lift, 0, 0)
    // left arm: hangs, lifts to check the watch
    lSh.eulerAngles = V(lerp(-0.05, -0.55, watch), 0, 0); lTw.eulerAngles = V(0, lerp(0, -1.15, watch), 0)
    lEl.eulerAngles = V(lerp(-0.12, -1.75, watch), 0, 0)
    // blink
    let bp = (t + 0.4).truncatingRemainder(dividingBy: 2.6)
    let open = bp < 0.14 ? 0.12 : 1.0
    for e in eyes { e.scale = V(1, 0.6 * open, 0.45) }
    // flower follows the hand, stays upright
    let hp = rHand.convertPosition(V(0, 0, 0), to: root)
    flower.position = SCNVector3(hp.x, hp.y - 0.06, hp.z)
    flower.eulerAngles = V(0.12 + 0.03 * sin(t * 1.4), 0.5, -0.1 + 0.04 * sin(t * 1.1))
    // breath
    if season == 2 {
        let p = (t - 7.2).truncatingRemainder(dividingBy: 2.3) / 2.3
        if p > 0 && p < 0.5 {
            let u = p / 0.5
            let mp = neck.convertPosition(V(0, hc.1 - 0.06, hc.2 + 0.16 + 0.3 * u), to: root)
            breath.isHidden = false; breath.position = mp
            let s = 0.03 + 0.12 * u; breath.scale = V(s, s * 0.8, s)
            breath.geometry!.firstMaterial!.transparency = CGFloat(0.28 * (1 - u))
        } else { breath.isHidden = true }
    } else { breath.isHidden = true }

    // camera
    var cp = (0.2, 1.45, 4.2), look = (0.05, 1.22, 0.0)
    if season == 0 { cp.2 = lerp(4.3, 3.9, t / 4) }
    else if season == 1 { cp.2 = lerp(4.2, 3.95, (t - 4) / 3) }
    else {
        let u = ss(8.4, 10.0, t)
        cp = (lerp(0.2, 0.45, u), lerp(1.45, 1.6, u), lerp(4.15, 2.1, u))
        look = (lerp(0.05, -0.12, u), lerp(1.22, 1.5, u), lerp(0, 0.3, u))
    }
    camNode.position = V(cp.0, cp.1, cp.2)
    camNode.look(at: V(look.0, look.1, look.2))
    let dx = cp.0 + 0.2, dy = cp.1 - 1.6, dz = cp.2 - 0.25
    cam.focusDistance = CGFloat(sqrt(dx * dx + dy * dy + dz * dz))
}

// ---------- render ----------
let device = MTLCreateSystemDefaultDevice()!
let renderer = SCNRenderer(device: device, options: nil)
renderer.scene = scene; renderer.pointOfView = camNode; renderer.autoenablesDefaultLighting = false
func frame(_ t: Double) -> CGImage {
    apply(t)
    let img = renderer.snapshot(atTime: t, with: CGSize(width: W, height: H), antialiasingMode: .multisampling4X)
    return img.cgImage(forProposedRect: nil, context: nil, hints: nil)!
}

let args = CommandLine.arguments
if args.count >= 4 && args[1] == "stills" {
    for a in args[3...] {
        let t = Double(a)!
        let rep = NSBitmapImageRep(cgImage: frame(t))
        let data = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])!
        let path = "\(args[2])/t_\(a).jpg"
        try! data.write(to: URL(fileURLWithPath: path)); print("wrote", path)
    }
} else if args.count >= 5 && args[1] == "video" {
    let out = URL(fileURLWithPath: args[2]); try? FileManager.default.removeItem(at: out)
    let t0 = Double(args[3])!, t1 = Double(args[4])!
    let writer = try! AVAssetWriter(outputURL: out, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 9_000_000]])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
    writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
    let n = Int((t1 - t0) * Double(FPS))
    for i in 0..<n {
        autoreleasepool {
            let img = frame(t0 + Double(i) / Double(FPS))
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            CVPixelBufferLockBaseAddress(pb!, [])
            let ctx = CGContext(data: CVPixelBufferGetBaseAddress(pb!), width: W, height: H, bitsPerComponent: 8,
                                bytesPerRow: CVPixelBufferGetBytesPerRow(pb!), space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
            CVPixelBufferUnlockBaseAddress(pb!, [])
            while !input.isReadyForMoreMediaData { usleep(2000) }
            adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(FPS)))
        }
        if i % 30 == 0 { print("frame \(i)/\(n)") }
    }
    input.markAsFinished()
    let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
    print("done", out.path, writer.status == .completed ? "ok" : "FAILED \(String(describing: writer.error))")
} else {
    print("usage: two_stops stills <dir> <t...> | video <out.mp4> <start> <end>")
}
