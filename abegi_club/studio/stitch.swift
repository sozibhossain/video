// Joins video clips into one MP4, with optional trimming. Keeps each clip's own sound.
// Build: swiftc -O stitch.swift -o stitch
// Use:   ./stitch out.mp4 clip1.mp4:0:6 clip2.mp4:1:7 clip3.mp4
//        each item is  path[:start_seconds:end_seconds]   (no times = whole clip)
// All clips should have the same size and orientation (e.g. all 9:16 from the same tool).

import AVFoundation

setbuf(stdout, nil)
let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: stitch out.mp4 clip[:start:end] ..."); exit(1) }
let outURL = URL(fileURLWithPath: args[1])
try? FileManager.default.removeItem(at: outURL)

let comp = AVMutableComposition()
let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
var aTrack: AVMutableCompositionTrack?
var cursor = CMTime.zero
var firstTransform: CGAffineTransform?

for item in args[2...] {
    let parts = item.components(separatedBy: ":")
    var path = item, t0: Double? = nil, t1: Double? = nil
    if parts.count >= 3, let a = Double(parts[parts.count - 2]), let b = Double(parts[parts.count - 1]) {
        path = parts[0..<(parts.count - 2)].joined(separator: ":"); t0 = a; t1 = b
    }
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    guard let v = asset.tracks(withMediaType: .video).first else { print("no video in", path); exit(1) }
    let dur = CMTimeGetSeconds(asset.duration)
    let start = max(0, t0 ?? 0), end = min(dur, t1 ?? dur)
    let range = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600),
                            duration: CMTime(seconds: end - start, preferredTimescale: 600))
    try! vTrack.insertTimeRange(range, of: v, at: cursor)
    if firstTransform == nil { firstTransform = v.preferredTransform; vTrack.preferredTransform = v.preferredTransform }
    if let a = asset.tracks(withMediaType: .audio).first {
        if aTrack == nil { aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) }
        try? aTrack!.insertTimeRange(range, of: a, at: cursor)
    }
    print(String(format: "+ %@  %.2fs-%.2fs  (%dx%d)", (path as NSString).lastPathComponent, start, end,
                 Int(v.naturalSize.width), Int(v.naturalSize.height)))
    cursor = CMTimeAdd(cursor, range.duration)
}

let export = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
export.outputURL = outURL; export.outputFileType = .mp4; export.shouldOptimizeForNetworkUse = true
let sem = DispatchSemaphore(value: 0)
export.exportAsynchronously { sem.signal() }
sem.wait()
if export.status == .completed {
    print(String(format: "done: %@  total %.2fs", outURL.path, CMTimeGetSeconds(cursor)))
} else {
    print("FAILED:", export.error?.localizedDescription ?? "unknown"); exit(1)
}
