import Foundation

/// Word sprint: 60 seconds of common words. Each word typed without a mistake grows the combo; the combo
/// multiplies the points (×1.0 up to ×3.0 at 20 clean words in a row). A mistake ends the combo.
public struct SprintScore: Equatable, Sendable {
    public private(set) var points = 0
    public private(set) var combo = 0
    public private(set) var bestCombo = 0
    public private(set) var words = 0
    private var wordHadMistake = false

    public init() {}

    public var multiplier: Double { 1 + Double(min(combo, 20)) / 10 }

    public mutating func mistake() { wordHadMistake = true; combo = 0 }

    /// Call when a word (and the space after it) is typed.
    public mutating func wordDone(_ word: String) {
        words += 1
        if wordHadMistake { combo = 0 } else { combo += 1; bestCombo = max(bestCombo, combo) }
        points += Int((Double(word.count * 10) * multiplier).rounded())
        wordHadMistake = false
    }

    public static let seconds = 60.0
}

/// Falling words: words drift down; type a word to clear it before it reaches the floor. Three lives.
/// Every 8 words the level goes up: words fall faster and come more often.
public struct FallingGame: Sendable {
    public struct Word: Identifiable, Equatable, Sendable {
        public let id: Int
        public let text: String
        public var x: Double        // 0…1 across
        public var y: Double        // 0 at the top … 1 at the floor
        public var typed = 0        // letters already typed
    }

    public private(set) var words: [Word] = []
    public private(set) var lives = 3
    public private(set) var score = 0
    public private(set) var cleared = 0
    public private(set) var level = 1
    public private(set) var mistakes = 0
    public private(set) var typedChars = 0
    public private(set) var elapsed = 0.0
    /// The word being typed, once its first letter was hit.
    public private(set) var activeID: Int?
    public var isOver: Bool { lives <= 0 }

    private var nextID = 0
    private var spawnIn = 0.3
    private var supply: [String]
    private var rng: SeededRandom

    public init(words: [String], seed: UInt64 = 1) {
        supply = words.filter { !$0.isEmpty }
        rng = SeededRandom(seed: seed)
    }

    /// Seconds a word needs from top to floor: 9 s at level 1, 10 % less each level, never under 3 s.
    public var fallSeconds: Double { max(3, 9 * pow(0.9, Double(level - 1))) }
    /// Seconds between new words: 2.2 s at level 1, shorter each level, never under 0.8 s.
    public var spawnEvery: Double { max(0.8, 2.2 * pow(0.88, Double(level - 1))) }

    /// Moves time on by `dt` seconds: words fall, new ones appear, words on the floor cost a life.
    public mutating func tick(_ dt: Double) {
        guard !isOver else { return }
        elapsed += dt
        for i in words.indices { words[i].y += dt / fallSeconds }
        let landed = words.filter { $0.y >= 1 }
        if !landed.isEmpty {
            lives = max(0, lives - landed.count)
            if let a = activeID, landed.contains(where: { $0.id == a }) { activeID = nil }
            words.removeAll { $0.y >= 1 }
        }
        spawnIn -= dt
        if spawnIn <= 0, !supply.isEmpty {
            spawnIn = spawnEvery
            let text = supply[Int(rng.next() % UInt64(supply.count))]
            let x = 0.08 + Double(rng.next() % 1000) / 1000 * 0.84
            words.append(Word(id: nextID, text: text, x: x, y: 0))
            nextID += 1
        }
    }

    /// One key press. A word is picked by its first letter (the lowest one first) and then typed to the end.
    @discardableResult
    public mutating func type(_ ch: Character) -> Outcome {
        guard !isOver else { return .ignored }
        if let a = activeID, let i = words.firstIndex(where: { $0.id == a }) {
            let w = words[i]
            let want = Array(w.text)[w.typed]
            guard ch == want else { mistakes += 1; return .wrong(expected: want) }
            words[i].typed += 1
            typedChars += 1
            if words[i].typed == w.text.count {
                score += w.text.count * 10 * level
                cleared += 1
                if cleared % 8 == 0 { level += 1 }
                words.remove(at: i)
                activeID = nil
                return .finished
            }
            return .correct
        }
        if ch == " " { return .ignored }
        let candidates = words.filter { $0.text.first == ch }.sorted { $0.y > $1.y }
        guard let pick = candidates.first, let i = words.firstIndex(where: { $0.id == pick.id }) else {
            mistakes += 1
            return .wrong(expected: words.max(by: { $0.y < $1.y })?.text.first ?? ch)
        }
        words[i].typed = 1
        typedChars += 1
        activeID = pick.id
        if words[i].text.count == 1 {
            score += 10 * level; cleared += 1; words.remove(at: i); activeID = nil; return .finished
        }
        return .correct
    }

    public var accuracy: Double {
        let total = typedChars + mistakes
        return total == 0 ? 1 : Double(typedChars) / Double(total)
    }
}

/// Ghost race: your best run on a track is replayed as a faint ghost caret. The first time, the ghost
/// runs at an even pace of `pace` words per minute.
public enum Ghost {
    /// How many characters the ghost has typed after `seconds`.
    public static func position(times: [Double]?, seconds: Double, length: Int, pace: Double = 25) -> Int {
        if let t = times, !t.isEmpty {
            var lo = 0, hi = t.count
            while lo < hi { let mid = (lo + hi) / 2; if t[mid] <= seconds { lo = mid + 1 } else { hi = mid } }
            return min(length, lo)
        }
        let perSecond = pace * 5 / 60
        return min(length, Int(seconds * perSecond))
    }

    /// The tracks to race: fixed texts, so the ghost always runs the same course.
    public static func tracks(_ library: TextLibrary, languages: [String]) -> [Passage] {
        let q = library.quotes(languages).filter { $0.text.count >= 80 }.sorted { $0.id < $1.id }
        return Array(q.prefix(8))
    }
}

/// A small random generator that always gives the same numbers for the same seed (for games and tests).
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    public mutating func next() -> UInt64 {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return state
    }
}
