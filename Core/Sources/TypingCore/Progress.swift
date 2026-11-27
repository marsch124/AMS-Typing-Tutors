import Foundation

/// How fast and how sure one key (or one pair of keys) is. Kept for every character you type.
public struct KeyStat: Codable, Equatable, Sendable {
    public var hits = 0              // times typed
    public var misses = 0            // times the first press was wrong
    public var timedCount = 0        // presses with a clean time
    public var totalSeconds = 0.0
    /// Recent values weigh more: each new press moves these 10 % towards it.
    public var recentSeconds = 0.0
    public var recentMissRate = 0.0

    public init() {}

    public mutating func add(missed: Bool, seconds: Double?) {
        hits += 1
        if missed { misses += 1 }
        recentMissRate = hits == 1 ? (missed ? 1 : 0) : recentMissRate * 0.9 + (missed ? 0.1 : 0)
        if let s = seconds {
            timedCount += 1
            totalSeconds += s
            recentSeconds = timedCount == 1 ? s : recentSeconds * 0.9 + s * 0.1
        }
    }

    /// Share of first presses that were right.
    public var accuracy: Double { hits == 0 ? 1 : 1 - Double(misses) / Double(hits) }
    public var recentAccuracy: Double { 1 - recentMissRate }
    /// The key's own speed in words per minute (one press = one fifth of a word).
    public var wpm: Double { recentSeconds > 0 ? 12 / recentSeconds : 0 }

    /// 0…1: how well this key is learnt against a target speed — speed and accuracy both count.
    public func mastery(target: Double) -> Double {
        guard hits >= 5, wpm > 0 else { return hits == 0 ? 0 : 0.1 }
        let speed = min(1, wpm / max(1, target))
        let sure = min(1, recentAccuracy / Course.passAccuracy)
        return speed * sure
    }

    private enum K: String, CodingKey { case hits, misses, timedCount, totalSeconds, recentSeconds, recentMissRate }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        hits = (try? c.decodeIfPresent(Int.self, forKey: .hits)) ?? 0
        misses = (try? c.decodeIfPresent(Int.self, forKey: .misses)) ?? 0
        timedCount = (try? c.decodeIfPresent(Int.self, forKey: .timedCount)) ?? 0
        totalSeconds = (try? c.decodeIfPresent(Double.self, forKey: .totalSeconds)) ?? 0
        recentSeconds = (try? c.decodeIfPresent(Double.self, forKey: .recentSeconds)) ?? 0
        recentMissRate = (try? c.decodeIfPresent(Double.self, forKey: .recentMissRate)) ?? 0
    }
}

/// Where a run was typed.
public enum RunMode: String, Codable, CaseIterable, Sendable {
    case lesson, practice, ghost, falling, daily, sprint

    public var title: String {
        switch self {
        case .lesson: return "Lesson"
        case .practice: return "Practice"
        case .ghost: return "Ghost race"
        case .falling: return "Falling words"
        case .daily: return "Daily challenge"
        case .sprint: return "Word sprint"
        }
    }
}

/// One finished run, as kept in the history.
public struct RunRecord: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var date: Date
    public var mode: RunMode
    public var detail: String           // "Lesson 4", "Quotes", "Daily challenge" …
    public var lesson: Int?
    public var wpm: Double
    public var accuracy: Double
    public var seconds: Double
    public var chars: Int
    public var mistakes: Int
    public var stars: Int?
    public var score: Int?               // the Arcade's points
    public var series: [Double]?         // speed in 5-second slices

    public init(date: Date, mode: RunMode, detail: String, lesson: Int? = nil, wpm: Double, accuracy: Double,
                seconds: Double, chars: Int, mistakes: Int, stars: Int? = nil, score: Int? = nil, series: [Double]? = nil) {
        self.date = date; self.mode = mode; self.detail = detail; self.lesson = lesson; self.wpm = wpm
        self.accuracy = accuracy; self.seconds = seconds; self.chars = chars; self.mistakes = mistakes
        self.stars = stars; self.score = score; self.series = series
    }

    private enum K: String, CodingKey { case id, date, mode, detail, lesson, wpm, accuracy, seconds, chars, mistakes, stars, score, series }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decodeIfPresent(UUID.self, forKey: .id)) ?? UUID()
        date = (try? c.decodeIfPresent(Date.self, forKey: .date)) ?? .distantPast
        mode = (try? c.decodeIfPresent(RunMode.self, forKey: .mode)) ?? .practice
        detail = (try? c.decodeIfPresent(String.self, forKey: .detail)) ?? ""
        lesson = try? c.decodeIfPresent(Int.self, forKey: .lesson)
        wpm = (try? c.decodeIfPresent(Double.self, forKey: .wpm)) ?? 0
        accuracy = (try? c.decodeIfPresent(Double.self, forKey: .accuracy)) ?? 0
        seconds = (try? c.decodeIfPresent(Double.self, forKey: .seconds)) ?? 0
        chars = (try? c.decodeIfPresent(Int.self, forKey: .chars)) ?? 0
        mistakes = (try? c.decodeIfPresent(Int.self, forKey: .mistakes)) ?? 0
        stars = try? c.decodeIfPresent(Int.self, forKey: .stars)
        score = try? c.decodeIfPresent(Int.self, forKey: .score)
        series = try? c.decodeIfPresent([Double].self, forKey: .series)
    }
}

/// The key sound.
public enum SoundPack: String, Codable, CaseIterable, Sendable {
    case soft, typewriter, bubble, crisp, off

    public var title: String {
        switch self {
        case .soft: return "Soft mechanical"
        case .typewriter: return "Typewriter"
        case .bubble: return "Bubbles"
        case .crisp: return "Crisp click"
        case .off: return "No key sound"
        }
    }
}

/// Your choices in Settings.
public struct TypingSettings: Codable, Equatable, Sendable {
    public var sound: SoundPack = .soft
    public var volume = 0.6
    public var mistakeSound = true
    public var dailyGoalMinutes = 10
    public var languages: [String] = ["en", "sv"]
    public var fadeWhileTyping = true
    public var showHands = true
    public var practiceSeconds = 60

    public init() {}

    private enum K: String, CodingKey { case sound, volume, mistakeSound, dailyGoalMinutes, languages, fadeWhileTyping, showHands, practiceSeconds }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        let def = TypingSettings()
        sound = (try? c.decodeIfPresent(SoundPack.self, forKey: .sound)) ?? def.sound
        volume = (try? c.decodeIfPresent(Double.self, forKey: .volume)) ?? def.volume
        mistakeSound = (try? c.decodeIfPresent(Bool.self, forKey: .mistakeSound)) ?? def.mistakeSound
        dailyGoalMinutes = (try? c.decodeIfPresent(Int.self, forKey: .dailyGoalMinutes)) ?? def.dailyGoalMinutes
        languages = (try? c.decodeIfPresent([String].self, forKey: .languages)) ?? def.languages
        if languages.isEmpty { languages = def.languages }
        fadeWhileTyping = (try? c.decodeIfPresent(Bool.self, forKey: .fadeWhileTyping)) ?? def.fadeWhileTyping
        showHands = (try? c.decodeIfPresent(Bool.self, forKey: .showHands)) ?? def.showHands
        practiceSeconds = (try? c.decodeIfPresent(Int.self, forKey: .practiceSeconds)) ?? def.practiceSeconds
    }
}

/// The best result of a lesson.
public struct LessonBest: Codable, Equatable, Sendable {
    public var stars = 0
    public var wpm = 0.0
    public var accuracy = 0.0
    public var tries = 0
    public init() {}
}

/// Everything the app keeps: settings, the course, every key's numbers, the history and the Arcade's records.
/// Saved as one JSON file; unknown or missing fields fall back to defaults, so older and newer files both open.
public struct TypingProgress: Codable, Equatable, Sendable {
    public var format = 1
    public var settings = TypingSettings()
    public var lessons: [String: LessonBest] = [:]
    public var keys: [String: KeyStat] = [:]
    public var pairs: [String: KeyStat] = [:]
    public var runs: [RunRecord] = []
    /// Ghost race: for each track, the seconds at which each character was typed in your best run.
    public var ghosts: [String: [Double]] = [:]
    public var arcadeBest: [String: Int] = [:]

    public init() {}

    public static let maxRuns = 5000

    private enum K: String, CodingKey { case format, settings, lessons, keys, pairs, runs, ghosts, arcadeBest }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        format = (try? c.decodeIfPresent(Int.self, forKey: .format)) ?? 1
        settings = (try? c.decodeIfPresent(TypingSettings.self, forKey: .settings)) ?? TypingSettings()
        lessons = (try? c.decodeIfPresent([String: LessonBest].self, forKey: .lessons)) ?? [:]
        keys = (try? c.decodeIfPresent([String: KeyStat].self, forKey: .keys)) ?? [:]
        pairs = (try? c.decodeIfPresent([String: KeyStat].self, forKey: .pairs)) ?? [:]
        runs = (try? c.decodeIfPresent([RunRecord].self, forKey: .runs)) ?? []
        ghosts = (try? c.decodeIfPresent([String: [Double]].self, forKey: .ghosts)) ?? [:]
        arcadeBest = (try? c.decodeIfPresent([String: Int].self, forKey: .arcadeBest)) ?? [:]
    }

    // MARK: Course

    public func best(_ lesson: Int) -> LessonBest { lessons[String(lesson)] ?? LessonBest() }

    /// A lesson is open when it is the first, or the one before has at least one star.
    public func isOpen(_ lesson: Int) -> Bool {
        lesson <= 1 || best(lesson - 1).stars > 0
    }

    /// The lesson to do next: the first open one without a star, else the last open one.
    public var currentLesson: Int {
        for l in Course.lessons where best(l.number).stars == 0 { return l.number }
        return Course.lessons.last?.number ?? 1
    }

    public var totalStars: Int { lessons.values.reduce(0) { $0 + $1.stars } }

    // MARK: Adding a run

    /// Adds a finished run: its key numbers, the history line and, for a lesson, its best.
    /// Returns what was new: a personal best for the mode, more stars for the lesson.
    @discardableResult
    public mutating func add(run: TypingRun, record: RunRecord) -> RunNews {
        var news = RunNews()
        for s in run.typedSamples {
            let ch = String(s.char).lowercased()
            if ch != " " && ch != "\n" {
                keys[ch, default: KeyStat()].add(missed: s.missed, seconds: s.seconds)
            }
            if let p = s.previous, p != " ", s.char != " " {
                let pair = (String(p) + String(s.char)).lowercased()
                pairs[pair, default: KeyStat()].add(missed: s.missed, seconds: s.seconds)
            }
        }
        if pairs.count > 600 { trimPairs() }
        // A record needs an earlier best to beat; lessons celebrate stars instead (their speeds differ by lesson).
        let before = bestWPM(record.mode)
        if record.mode != .lesson, record.mode != .falling, record.seconds >= 10, before > 0, record.wpm > before {
            news.personalBest = true
        }
        if let n = record.lesson {
            var b = best(n)
            let before = b.stars
            b.tries += 1
            b.stars = max(b.stars, record.stars ?? 0)
            if record.wpm > b.wpm { b.wpm = record.wpm }
            if record.accuracy > b.accuracy { b.accuracy = record.accuracy }
            lessons[String(n)] = b
            news.newStars = max(0, b.stars - before)
            news.unlockedLesson = before == 0 && b.stars > 0 && Course.lesson(n + 1) != nil ? n + 1 : nil
        }
        runs.append(record)
        if runs.count > Self.maxRuns { runs.removeFirst(runs.count - Self.maxRuns) }
        return news
    }

    /// Keeps the 400 pairs typed most.
    mutating func trimPairs() {
        let keep = pairs.sorted { $0.value.hits > $1.value.hits }.prefix(400)
        pairs = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, $0.value) })
    }

    /// The best speed of a mode, over runs of at least 10 seconds.
    public func bestWPM(_ mode: RunMode? = nil) -> Double {
        runs.filter { ($0.mode == mode || mode == nil) && $0.seconds >= 10 && $0.mode != .falling }.map(\.wpm).max() ?? 0
    }
}

/// What a finished run brought.
public struct RunNews: Equatable, Sendable {
    public var personalBest = false
    public var newStars = 0
    public var unlockedLesson: Int?
    public init() {}
}
