import AVFoundation
import TypingCore

/// Key sounds, made by the app itself (no sound files): short buffers played by a small pool of players,
/// so a click starts within a few milliseconds and fast typing never cuts a sound off.
@MainActor
final class SoundPlayer {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var started = false
    private var pack: SoundPack = .soft
    private var volume: Float = 0.6
    private var mistakeOn = true
    private var cache: [String: [AVAudioPCMBuffer]] = [:]
    /// Picture mode: silent.
    var muted = false

    func apply(_ s: TypingSettings) {
        pack = s.sound
        volume = Float(max(0, min(1, s.volume)))
        mistakeOn = s.mistakeSound
        engine.mainMixerNode.outputVolume = volume
    }

    // MARK: What the app plays

    func key(space: Bool = false) {
        guard pack != .off else { return }
        play(variant(pack.rawValue + (space ? "-space" : "")))
    }

    func mistake() { if mistakeOn { play(variant("mistake")) } }
    func lineEnd() { if pack == .typewriter { play(variant("bell")) } }
    func success() { guard pack != .off || mistakeOn else { return }; play(variant("success")) }
    func record() { play(variant("record")) }
    func star() { play(variant("star")) }

    /// Settings › Try: a few keys of a pack.
    func preview(_ p: SoundPack) {
        let old = pack
        pack = p
        for i in 0..<4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.14) { [weak self] in self?.key(space: i == 3) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in self?.pack = old; if p == .typewriter { self?.play(self?.variant("bell")) } }
    }

    // MARK: Playing

    private func play(_ buffer: AVAudioPCMBuffer?) {
        guard let buffer, !muted else { return }
        startIfNeeded()
        guard started, !players.isEmpty else { return }
        let p = players[next]
        next = (next + 1) % players.count
        p.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !p.isPlaying { p.play() }
    }

    private func startIfNeeded() {
        guard !started else { return }
        for _ in 0..<8 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        engine.mainMixerNode.outputVolume = volume
        do { try engine.start(); started = true } catch { started = false }
    }

    /// Each sound comes in four slightly different variants, so a run of keys does not sound like a machine gun.
    private func variant(_ name: String) -> AVAudioPCMBuffer? {
        if cache[name] == nil { cache[name] = (0..<4).compactMap { make(name, wobble: 1 + (Double($0) - 1.5) * 0.035) } }
        return cache[name]?.randomElement()
    }

    // MARK: Making the sounds

    private func make(_ name: String, wobble w: Double) -> AVAudioPCMBuffer? {
        switch name {
        case "soft": return synth(0.09) { t, n in            // deep "thock": low body + a soft top click
            0.55 * sin(2 * .pi * 150 * w * t) * exp(-t * 55) + 0.18 * n * exp(-t * 900) + 0.12 * sin(2 * .pi * 600 * w * t) * exp(-t * 120) }
        case "soft-space": return synth(0.11) { t, n in
            0.6 * sin(2 * .pi * 110 * w * t) * exp(-t * 45) + 0.2 * n * exp(-t * 700) }
        case "typewriter": return synth(0.07) { t, n in      // sharp strike + metal
            0.5 * n * exp(-t * 400) + 0.25 * sin(2 * .pi * 2300 * w * t) * exp(-t * 160) + 0.3 * sin(2 * .pi * 180 * t) * exp(-t * 80) }
        case "typewriter-space": return synth(0.09) { t, n in
            0.45 * n * exp(-t * 250) + 0.35 * sin(2 * .pi * 120 * t) * exp(-t * 60) }
        case "bubble": return synth(0.07) { t, _ in          // a little pop, rising
            let f = 380 * w + 5200 * t
            return 0.5 * sin(2 * .pi * f * t) * exp(-t * 60) }
        case "bubble-space": return synth(0.09) { t, _ in
            0.5 * sin(2 * .pi * (260 * w + 3000 * t) * t) * exp(-t * 45) }
        case "crisp": return synth(0.04) { t, n in           // bright, short tick
            0.4 * n * exp(-t * 1400) + 0.3 * sin(2 * .pi * 3200 * w * t) * exp(-t * 300) }
        case "crisp-space": return synth(0.05) { t, n in
            0.4 * n * exp(-t * 900) + 0.3 * sin(2 * .pi * 1800 * w * t) * exp(-t * 200) }
        case "mistake": return synth(0.16) { t, _ in         // soft low tone sliding down — no buzzer
            let f = 210 - 160 * t
            return 0.38 * sin(2 * .pi * f * t) * min(1, t * 200) * exp(-t * 18) }
        case "bell": return synth(0.7) { t, _ in
            0.25 * (sin(2 * .pi * 2093 * t) + 0.5 * sin(2 * .pi * 4186 * t) + 0.3 * sin(2 * .pi * 3140 * t)) * exp(-t * 6) }
        case "success": return chord([523.25, 659.25, 783.99], step: 0.09, length: 0.6)
        case "record": return chord([523.25, 659.25, 783.99, 1046.5], step: 0.08, length: 0.9)
        case "star": return chord([880, 1318.5], step: 0.07, length: 0.5)
        default: return nil
        }
    }

    private func synth(_ seconds: Double, _ f: (Double, Double) -> Double) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(seconds * format.sampleRate)
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), let d = b.floatChannelData?[0] else { return nil }
        b.frameLength = frames
        var noise = SeededRandom(seed: UInt64.random(in: 1...UInt64.max))
        for i in 0..<Int(frames) {
            let t = Double(i) / format.sampleRate
            let n = Double(Int64(bitPattern: noise.next()) % 1000) / 1000
            let fadeOut = min(1, (seconds - t) * 80)
            d[i] = Float(max(-1, min(1, f(t, n) * fadeOut)))
        }
        return b
    }

    private func chord(_ notes: [Double], step: Double, length: Double) -> AVAudioPCMBuffer? {
        synth(length + step * Double(notes.count)) { t, _ in
            var v = 0.0
            for (i, f) in notes.enumerated() {
                let s = t - Double(i) * step
                if s > 0 { v += 0.2 * sin(2 * .pi * f * s) * exp(-s * 5) * min(1, s * 300) }
            }
            return v
        }
    }
}
