import Foundation

/// What happened to one key press.
public enum Outcome: Equatable, Sendable {
    case correct
    case wrong(expected: Character)
    case finished
    case ignored
}

/// One typing run over a text. The cursor waits for the right key: a wrong key is counted as a
/// mistake and the letter is marked, but you never type past a mistake — accuracy before speed.
///
/// Speed is the usual measure: five characters count as one word; minutes run from the first key.
public struct TypingRun: Sendable {
    public let target: [Character]
    public private(set) var position = 0
    /// Places where the first press was wrong.
    public private(set) var missed: Set<Int> = []
    /// Every wrong key press, also several on the same letter.
    public private(set) var wrongPresses = 0
    /// Seconds after the start when each place was typed right (first place = 0).
    public private(set) var times: [Double] = []
    public private(set) var start: Double?
    /// The wrong character last typed at the current place, for showing it.
    public private(set) var lastWrong: Character?

    public init(text: String) { target = Array(text) }

    public var isFinished: Bool { position >= target.count }
    public var expected: Character? { position < target.count ? target[position] : nil }

    public mutating func type(_ ch: Character, at time: Double) -> Outcome {
        guard !isFinished else { return .ignored }
        if start == nil { start = time }
        let t = time - (start ?? time)
        let want = target[position]
        if ch == want || (ch == "\r" && want == "\n") {
            times.append(t)
            position += 1
            lastWrong = nil
            return isFinished ? .finished : .correct
        }
        wrongPresses += 1
        missed.insert(position)
        lastWrong = ch
        return .wrong(expected: want)
    }

    /// Seconds from the first key to the last right one (or to `now` while a timed run is going).
    public func elapsed(now: Double? = nil) -> Double {
        guard let s = start else { return 0 }
        if let now { return max(0, now - s) }
        return times.last ?? 0
    }

    /// Words per minute (5 characters = 1 word), counted over the characters typed right.
    public func wpm(now: Double? = nil) -> Double {
        let secs = elapsed(now: now)
        guard position >= 2, secs > 0.5 else { return 0 }
        let chars = now == nil ? Double(position - 1) : Double(position)
        return chars / 5 / (secs / 60)
    }

    /// Right presses ÷ all presses.
    public var accuracy: Double {
        let total = position + wrongPresses
        guard total > 0 else { return 1 }
        return Double(position) / Double(total)
    }

    /// Speed in slices of `slice` seconds, for the little chart after a run.
    public func speedSeries(slice: Double = 5) -> [Double] {
        guard let last = times.last, last > 0 else { return [] }
        let count = Int((last / slice).rounded(.up))
        var out: [Double] = []
        for i in 0..<max(1, count) {
            let a = Double(i) * slice, b = a + slice
            let n = times.filter { $0 > a && $0 <= b }.count
            let span = min(b, last) - a
            if span > 0.5 { out.append(Double(n) / 5 / (span / 60)) }
        }
        return out
    }

    /// The text typed so far, with the places of the first mistakes — for saving to statistics.
    public var typedSamples: [(char: Character, previous: Character?, missed: Bool, seconds: Double?)] {
        var out: [(Character, Character?, Bool, Double?)] = []
        for i in 0..<position {
            let prev: Character? = i > 0 ? target[i - 1] : nil
            var secs: Double?
            if i > 0, !missed.contains(i), !missed.contains(i - 1) {
                let d = times[i] - times[i - 1]
                if d > 0, d <= 2.0 { secs = d }
            }
            out.append((target[i], prev, missed.contains(i), secs))
        }
        return out
    }
}
