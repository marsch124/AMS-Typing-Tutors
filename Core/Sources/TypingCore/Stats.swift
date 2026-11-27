import Foundation

/// Read-outs for Today and Statistics, all worked out from the saved runs.
public struct Stats {
    public let progress: TypingProgress
    public let calendar: Calendar

    public init(_ progress: TypingProgress, calendar: Calendar = .current) {
        self.progress = progress
        self.calendar = calendar
    }

    var goal: Double { Double(max(1, progress.settings.dailyGoalMinutes)) }

    /// Minutes typed on the day of `date`.
    public func minutes(on date: Date) -> Double {
        progress.runs.filter { calendar.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.seconds } / 60
    }

    /// Days in a row on which the daily goal was reached. Today counts once reached; until then the streak
    /// runs up to yesterday, so it is not lost in the morning.
    public func streak(today: Date = Date()) -> Int {
        var day = calendar.startOfDay(for: today)
        if minutes(on: day) < goal { day = calendar.date(byAdding: .day, value: -1, to: day)! }
        var n = 0
        let byDay = minutesByDay()
        while (byDay[day] ?? 0) >= goal {
            n += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return n
    }

    /// The longest streak ever.
    public func bestStreak() -> Int {
        let days = minutesByDay().filter { $0.value >= goal }.keys.sorted()
        var best = 0, run = 0
        var prev: Date?
        for d in days {
            if let p = prev, calendar.date(byAdding: .day, value: 1, to: p) == d { run += 1 } else { run = 1 }
            best = max(best, run)
            prev = d
        }
        return best
    }

    public func minutesByDay() -> [Date: Double] {
        var out: [Date: Double] = [:]
        for r in progress.runs { out[calendar.startOfDay(for: r.date), default: 0] += r.seconds / 60 }
        return out
    }

    /// One point per day with typing: average speed and accuracy (weighted by characters), for the charts.
    public struct DayPoint: Identifiable, Equatable {
        public let day: Date
        public let wpm: Double
        public let accuracy: Double
        public let minutes: Double
        public var id: Date { day }
    }

    public func days(last count: Int, today: Date = Date()) -> [DayPoint] {
        let start = calendar.date(byAdding: .day, value: -(count - 1), to: calendar.startOfDay(for: today))!
        var groups: [Date: [RunRecord]] = [:]
        for r in progress.runs where r.date >= start && r.mode != .falling {
            groups[calendar.startOfDay(for: r.date), default: []].append(r)
        }
        return groups.keys.sorted().map { d in
            let rs = groups[d]!
            let chars = Double(max(1, rs.reduce(0) { $0 + $1.chars }))
            let wpm = rs.reduce(0) { $0 + $1.wpm * Double($1.chars) } / chars
            let acc = rs.reduce(0) { $0 + $1.accuracy * Double($1.chars) } / chars
            return DayPoint(day: d, wpm: wpm, accuracy: acc, minutes: rs.reduce(0) { $0 + $1.seconds } / 60)
        }
    }

    /// Keys typed at least `minHits` times, weakest first: missed most, then slowest.
    public func weakestKeys(_ count: Int = 3, minHits: Int = 8) -> [(key: String, stat: KeyStat)] {
        let target = Double(Course.lesson(progress.currentLesson)?.targetWPM ?? 20)
        return progress.keys
            .filter { $0.value.hits >= minHits && $0.key.first?.isLetter == true }
            .sorted { weakness($0.value, target) > weakness($1.value, target) }
            .prefix(count)
            .map { ($0.key, $0.value) }
    }

    /// The pairs of letters that trip you most.
    public func weakestPairs(_ count: Int = 5, minHits: Int = 6) -> [(pair: String, stat: KeyStat)] {
        let target = 20.0
        return progress.pairs
            .filter { $0.value.hits >= minHits }
            .sorted { weakness($0.value, target) > weakness($1.value, target) }
            .prefix(count)
            .map { ($0.key, $0.value) }
    }

    func weakness(_ s: KeyStat, _ target: Double) -> Double {
        let slow = s.wpm > 0 ? max(0, 1 - s.wpm / target) : 0.5
        return s.recentMissRate * 4 + slow
    }

    public var totalMinutes: Double { progress.runs.reduce(0) { $0 + $1.seconds } / 60 }
    public var totalChars: Int { progress.runs.reduce(0) { $0 + $1.chars } }

    /// Best speed per place to type, for the Personal bests tiles.
    public func bests() -> [(mode: RunMode, wpm: Double)] {
        [RunMode.practice, .daily, .ghost, .sprint, .lesson].compactMap { m in
            let b = progress.bestWPM(m)
            return b > 0 ? (m, b) : nil
        }
    }

    /// The average speed of the last `n` runs (lessons and practice), or 0.
    public func recentWPM(_ n: Int = 10) -> Double {
        let rs = progress.runs.filter { $0.mode != .falling && $0.seconds >= 10 }.suffix(n)
        guard !rs.isEmpty else { return 0 }
        return rs.reduce(0) { $0 + $1.wpm } / Double(rs.count)
    }
}
