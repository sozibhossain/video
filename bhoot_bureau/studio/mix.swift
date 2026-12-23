// Bhoot Bureau sound mixer.
// usage: swift mix.swift <story_folder> <mixplan.json>
// Reads the plan, builds the narration (longer pauses, heavier tone, light reverb),
// lays music beds and sound effects around it, and writes:
//   <out>.wav            the finished mix, 44.1 kHz stereo
//   <out>.timing.json    where every spoken word lands in the finished mix
import AVFoundation
import Foundation

let SR = 44100.0

struct At: Codable { var t: Double?; var sec: String?; var w: Int?; var edge: String?; var plus: Double? }
struct Section: Codable {
    var id: String; var file: String; var words: String
    var trimEnd: Double?; var trimStart: Double?; var gapBefore: Double?
    var pauses: [String: Double]?      // extra pause after word index
}
struct Voice: Codable {
    var sentenceGap: Double; var commaGap: Double?
    var lowShelfDb: Double; var reverbWet: Double; var gainDb: Double?
    var sections: [Section]
}
struct Bed: Codable {
    var file: String; var from: At?; var to: At?
    var gainDb: Double; var duckDb: Double?; var fadeIn: Double?; var fadeOut: Double?
}
struct Fx: Codable {
    var file: String; var at: At; var gainDb: Double
    var fadeIn: Double?; var fadeOut: Double?; var pan: Double?; var maxLen: Double?
}
struct Plan: Codable { var voice: Voice; var beds: [Bed]; var fx: [Fx]; var tail: Double; var out: String }
struct Word: Codable { var text: String; var start: Double; var end: Double }

func db(_ d: Double) -> Float { Float(pow(10.0, d / 20.0)) }

func load(_ path: String) -> ([Float], [Float]) {
    let f = try! AVAudioFile(forReading: URL(fileURLWithPath: path))
    let fmt = f.processingFormat
    let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(f.length))!
    try! f.read(into: buf)
    let n = Int(buf.frameLength)
    var l = Array(UnsafeBufferPointer(start: buf.floatChannelData![0], count: n))
    var r = fmt.channelCount > 1 ? Array(UnsafeBufferPointer(start: buf.floatChannelData![1], count: n)) : l
    if abs(fmt.sampleRate - SR) > 1 {           // simple linear resample
        let ratio = fmt.sampleRate / SR
        let m = Int(Double(n) / ratio)
        func rs(_ a: [Float]) -> [Float] {
            var o = [Float](repeating: 0, count: m)
            for i in 0..<m { let x = Double(i) * ratio; let k = Int(x); let fr = Float(x - Double(k))
                o[i] = a[k] * (1 - fr) + a[min(k + 1, n - 1)] * fr }
            return o
        }
        l = rs(l); r = rs(r)
    }
    return (l, r)
}

// Bring a bed or effect to a common loudness (-20 dB RMS over its audible part),
// so gainDb in the plan means the same thing for every file.
func leveled(_ lr: ([Float], [Float])) -> ([Float], [Float]) {
    var sum = 0.0, n = 0.0; var peak: Float = 0
    for i in 0..<lr.0.count {
        let m = (lr.0[i] + lr.1[i]) / 2; peak = max(peak, abs(lr.0[i]), abs(lr.1[i]))
        if abs(m) > 0.003 { sum += Double(m * m); n += 1 }
    }
    guard n > 0 else { return lr }
    let rms = Float(sqrt(sum / n))
    let g = min(0.1 / rms, 0.98 / max(peak, 0.0001))
    return (lr.0.map { $0 * g }, lr.1.map { $0 * g })
}

// ---- narration: stretch pauses -------------------------------------------------
func stretch(_ v: [Float], _ words: [Word], _ s: Section, _ voice: Voice) -> ([Float], [Word]) {
    var src = v
    var ws = words
    if let te = s.trimEnd {
        let n = min(src.count, Int(te * SR)); src = Array(src[0..<n])
        let f = Int(0.04 * SR); for i in 0..<min(f, n) { src[n - 1 - i] *= Float(i) / Float(f) }
        ws = ws.filter { $0.end <= te }
    }
    if let ts = s.trimStart {            // start the section part-way in (used by the shorts)
        let n = min(src.count, Int(ts * SR)); src = Array(src[n...])
        let f = Int(0.03 * SR); for i in 0..<min(f, src.count) { src[i] *= Float(i) / Float(f) }
        ws = ws.filter { $0.start >= ts - 0.05 }.map { Word(text: $0.text, start: $0.start - ts, end: $0.end - ts) }
    }
    var out = [Float](); out.reserveCapacity(src.count * 2)
    var outWords = [Word]()
    var cursor = 0; var shift = 0.0
    let fade = Int(0.008 * SR)
    for i in 0..<ws.count {
        outWords.append(Word(text: ws[i].text, start: ws[i].start + shift, end: ws[i].end + shift))
        guard i + 1 < ws.count else { break }
        let gap = ws[i + 1].start - ws[i].end
        let t = ws[i].text.trimmingCharacters(in: CharacterSet(charactersIn: "\"'”’"))
        var target = gap
        if t.hasSuffix(".") || t.hasSuffix("?") || t.hasSuffix("!") { target = max(gap, voice.sentenceGap) }
        else if t.hasSuffix(","), let c = voice.commaGap { target = max(gap, c) }
        if let p = s.pauses?[String(i)] { target = max(gap, p) }
        let extra = target - gap
        if extra < 0.02 { continue }
        // quietest 20 ms window inside the gap
        let a = max(cursor, Int((ws[i].end - 0.02) * SR)), b = min(src.count - 1, Int((ws[i + 1].start + 0.02) * SR))
        let win = Int(0.02 * SR)
        var best = (a + b) / 2, bestE = Float.greatestFiniteMagnitude
        if b - a > win {
            var j = a
            while j + win <= b {
                var e: Float = 0; for k in j..<(j + win) { e += src[k] * src[k] }
                if e < bestE { bestE = e; best = j + win / 2 }
                j += win / 4
            }
        }
        var chunk = Array(src[cursor..<best])
        for k in 0..<min(fade, chunk.count) { chunk[chunk.count - 1 - k] *= Float(k) / Float(fade) }
        out += chunk
        out += [Float](repeating: 0, count: Int(extra * SR))
        cursor = best
        for k in 0..<min(fade, src.count - cursor) { src[cursor + k] *= Float(k) / Float(fade) }
        shift += extra
    }
    out += src[cursor...]
    return (out, outWords)
}

// ---- tone: low shelf -----------------------------------------------------------
func lowShelf(_ x: inout [Float], gainDb: Double, freq: Double) {
    let A = pow(10.0, gainDb / 40.0), w0 = 2 * Double.pi * freq / SR
    let cosw = cos(w0), sinw = sin(w0), S = 0.9
    let alpha = sinw / 2 * sqrt((A + 1 / A) * (1 / S - 1) + 2)
    let sq = 2 * sqrt(A) * alpha
    let b0 = A * ((A + 1) - (A - 1) * cosw + sq), b1 = 2 * A * ((A - 1) - (A + 1) * cosw), b2 = A * ((A + 1) - (A - 1) * cosw - sq)
    let a0 = (A + 1) + (A - 1) * cosw + sq, a1 = -2 * ((A - 1) + (A + 1) * cosw), a2 = (A + 1) + (A - 1) * cosw - sq
    var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
    for i in 0..<x.count {
        let xi = Double(x[i])
        let y = (b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2 = x1; x1 = xi; y2 = y1; y1 = y; x[i] = Float(y)
    }
}

// ---- reverb (Freeverb) -----------------------------------------------------------
func reverb(_ x: [Float], spread: Int) -> [Float] {
    let combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map { $0 + spread }
    let alls = [556, 441, 341, 225].map { $0 + spread }
    let room: Float = 0.86, damp: Float = 0.45
    var out = [Float](repeating: 0, count: x.count)
    for c in combs {
        var buf = [Float](repeating: 0, count: c); var idx = 0; var store: Float = 0
        for i in 0..<x.count {
            let y = buf[idx]; store = y * (1 - damp) + store * damp
            buf[idx] = x[i] * 0.015 + store * room
            idx += 1; if idx == c { idx = 0 }
            out[i] += y
        }
    }
    for a in alls {
        var buf = [Float](repeating: 0, count: a); var idx = 0
        for i in 0..<out.count {
            let b = buf[idx]; let y = -out[i] + b
            buf[idx] = out[i] + b * 0.5
            idx += 1; if idx == a { idx = 0 }
            out[i] = y
        }
    }
    return out
}

// ---- main ------------------------------------------------------------------------
let args = CommandLine.arguments
guard args.count == 3 else { print("usage: swift mix.swift <story_folder> <mixplan.json>"); exit(1) }
let root = args[1]
func P(_ p: String) -> String { p.hasPrefix("/") ? p : root + "/" + p }
let plan = try! JSONDecoder().decode(Plan.self, from: Data(contentsOf: URL(fileURLWithPath: P(args[2]))))

// narration track
var voice = [Float]()
var timing = [String: [Word]]()
var sectionSpan = [String: (Double, Double)]()
for s in plan.voice.sections {
    let (l, _) = load(P(s.file))
    let words = try! JSONDecoder().decode([Word].self, from: Data(contentsOf: URL(fileURLWithPath: P(s.words))))
    let (st, sw) = stretch(l, words, s, plan.voice)
    voice += [Float](repeating: 0, count: Int((s.gapBefore ?? 1.5) * SR))
    let off = Double(voice.count) / SR
    timing[s.id] = sw.map { Word(text: $0.text, start: $0.start + off, end: $0.end + off) }
    voice += st
    sectionSpan[s.id] = (off, Double(voice.count) / SR)
}
let total = voice.count + Int(plan.tail * SR)
voice += [Float](repeating: 0, count: total - voice.count)

func resolve(_ a: At?, _ dflt: Double) -> Double {
    guard let a = a else { return dflt }
    if let t = a.t { return t + (a.plus ?? 0) }
    guard let sec = a.sec, let ws = timing[sec] else { return dflt }
    if let w = a.w {
        let word = ws[w < 0 ? ws.count + w : w]
        return (a.edge == "end" ? word.end : word.start) + (a.plus ?? 0)
    }
    let span = sectionSpan[sec]!
    return (a.edge == "end" ? span.1 : span.0) + (a.plus ?? 0)
}

// tone + level
lowShelf(&voice, gainDb: plan.voice.lowShelfDb, freq: 160)
var peak: Float = 0; for v in voice { peak = max(peak, abs(v)) }
let vg = db(-3) / max(peak, 0.001) * db(plan.voice.gainDb ?? 0)
for i in 0..<voice.count { voice[i] *= vg }

// voice activity for ducking
var act = [Float](repeating: 0, count: total)
do {
    var e: Float = 0
    let up = Float(1 - exp(-1 / (0.06 * SR))), down = Float(1 - exp(-1 / (0.9 * SR)))
    for i in 0..<total {
        let a = min(1, abs(voice[i]) * 12)
        e += (a > e ? up : down) * (a - e)
        act[i] = e
    }
}

var L = [Float](repeating: 0, count: total), R = [Float](repeating: 0, count: total)
let wet = Float(plan.voice.reverbWet)
let rl = reverb(voice, spread: 0), rr = reverb(voice, spread: 23)
for i in 0..<total { L[i] = voice[i] + rl[i] * wet; R[i] = voice[i] + rr[i] * wet }

for b in plan.beds {
    let (bl, br) = leveled(load(P(b.file)))
    let s0 = Int(resolve(b.from, 0) * SR), s1 = min(total, Int(resolve(b.to, Double(total) / SR) * SR))
    let g = db(b.gainDb), duck = db(b.duckDb ?? 0)
    let fi = Int((b.fadeIn ?? 1) * SR), fo = Int((b.fadeOut ?? 2) * SR)
    guard s1 > s0 else { continue }
    for i in s0..<s1 {
        let k = (i - s0) % bl.count
        var a = g * (1 - (1 - duck) * act[i])
        if i - s0 < fi { a *= Float(i - s0) / Float(fi) }
        if s1 - i < fo { a *= Float(s1 - i) / Float(fo) }
        L[i] += bl[k] * a; R[i] += br[k] * a
    }
}

for f in plan.fx {
    let (fl, fr) = leveled(load(P(f.file)))
    let s0 = max(0, Int(resolve(f.at, 0) * SR))
    let n = min(fl.count, Int((f.maxLen ?? 1e9) * SR), total - s0)
    guard n > 0 else { continue }
    let g = db(f.gainDb), pan = Float(f.pan ?? 0)
    let gl = g * min(1, 1 - pan), gr = g * min(1, 1 + pan)
    let fi = Int((f.fadeIn ?? 0.02) * SR), fo = Int((f.fadeOut ?? 0.3) * SR)
    for i in 0..<n {
        var a: Float = 1
        if i < fi { a *= Float(i) / Float(fi) }
        if n - i < fo { a *= Float(n - i) / Float(fo) }
        L[s0 + i] += fl[i] * a * gl; R[s0 + i] += fr[i] * a * gr
    }
}

// master: soft limit, then peak at -1 dB
var mp: Float = 0
for i in 0..<total { L[i] = tanh(L[i] * 1.1); R[i] = tanh(R[i] * 1.1); mp = max(mp, abs(L[i]), abs(R[i])) }
let mg = db(-1) / max(mp, 0.001)

// write 16-bit WAV
var data = Data()
func u32(_ v: UInt32) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 4)) }
func u16(_ v: UInt16) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 2)) }
let bytes = UInt32(total * 4)
data.append("RIFF".data(using: .ascii)!); u32(36 + bytes); data.append("WAVEfmt ".data(using: .ascii)!)
u32(16); u16(1); u16(2); u32(UInt32(SR)); u32(UInt32(SR) * 4); u16(4); u16(16)
data.append("data".data(using: .ascii)!); u32(bytes)
var pcm = [Int16](repeating: 0, count: total * 2)
for i in 0..<total { pcm[2 * i] = Int16(max(-1, min(1, L[i] * mg)) * 32767); pcm[2 * i + 1] = Int16(max(-1, min(1, R[i] * mg)) * 32767) }
pcm.withUnsafeBufferPointer { data.append(Data(buffer: $0)) }
try! data.write(to: URL(fileURLWithPath: P(plan.out + ".wav")))

struct Timing: Codable { var duration: Double; var sections: [String: [Double]]; var words: [String: [Word]] }
let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
try! enc.encode(Timing(duration: Double(total) / SR, sections: sectionSpan.mapValues { [$0.0, $0.1] }, words: timing))
    .write(to: URL(fileURLWithPath: P(plan.out + ".timing.json")))
print(String(format: "wrote %@.wav  %.2f s", plan.out, Double(total) / SR))
for s in plan.voice.sections { let sp = sectionSpan[s.id]!; print(String(format: "  %@  %.2f – %.2f", s.id, sp.0, sp.1)) }
