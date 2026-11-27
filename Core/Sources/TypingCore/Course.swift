import Foundation

/// The four parts of the course, in the order they are learnt.
public enum Stage: String, Codable, CaseIterable, Sendable {
    case homeRow, topRow, bottomRow, more

    public var title: String {
        switch self {
        case .homeRow: return "Home row"
        case .topRow: return "Top row"
        case .bottomRow: return "Bottom row"
        case .more: return "Capitals, numbers and real text"
        }
    }
}

/// What a lesson asks you to type.
public enum LessonKind: String, Codable, Sendable {
    case newKeys     // one or two new keys, mixed with the ones you know
    case review      // everything so far, weak keys more often
    case capitals    // words starting with a capital letter (Shift)
    case sentences   // short sentences with capitals, commas and full stops
    case numbers     // digits mixed with words
    case symbols     // ? ! : ; " ( ) around words
    case quotes      // real quotes
    case openings    // first lines of classic books
    case test        // the final test: common words for two minutes
}

/// One lesson of the course.
public struct Lesson: Identifiable, Hashable, Codable, Sendable {
    public let number: Int
    public let stage: Stage
    public let kind: LessonKind
    public let title: String
    /// The keys this lesson brings in, as the characters they type (lower case).
    public let newKeys: [String]
    /// The speed to reach (words per minute) together with 95 % accuracy for the first star.
    public let targetWPM: Int
    public var id: Int { number }

    /// The headline on the lesson card: "New letters: F and J", "Review: home row" …
    public var headline: String {
        switch kind {
        case .newKeys:
            let names = newKeys.map { $0.uppercased() }
            let joined = names.count > 1 ? names.dropLast().joined(separator: ", ") + " and " + names.last! : names.first ?? ""
            let allDigits = newKeys.allSatisfy { $0.first?.isNumber == true }
            return (allDigits ? "New numbers: " : (newKeys.count > 1 ? "New letters: " : "New letter: ")) + joined
        case .numbers:
            return "New numbers: " + newKeys.joined(separator: " ")
        case .symbols:
            return "New signs: " + newKeys.joined(separator: " ")
        default:
            return title
        }
    }
}

/// The course: 30 lessons from the home row to real texts. A lesson opens when the one before has a star.
public enum Course {
    /// A star needs at least this accuracy — accuracy before speed.
    public static let passAccuracy = 0.95

    public static let lessons: [Lesson] = {
        var n = 0
        func l(_ stage: Stage, _ kind: LessonKind, _ title: String, _ keys: [String], _ wpm: Int) -> Lesson {
            n += 1
            return Lesson(number: n, stage: stage, kind: kind, title: title, newKeys: keys, targetWPM: wpm)
        }
        return [
            l(.homeRow, .newKeys, "Index fingers", ["f", "j"], 10),
            l(.homeRow, .newKeys, "Middle fingers", ["d", "k"], 10),
            l(.homeRow, .newKeys, "Ring fingers", ["s", "l"], 10),
            l(.homeRow, .newKeys, "Little fingers", ["a", "ö"], 12),
            l(.homeRow, .newKeys, "Stretch inwards", ["g", "h"], 12),
            l(.homeRow, .newKeys, "Little finger reach", ["ä"], 12),
            l(.homeRow, .review, "Review: home row", [], 14),
            l(.topRow, .newKeys, "Up with the middle fingers", ["e", "i"], 14),
            l(.topRow, .newKeys, "Up with the index fingers", ["r", "u"], 14),
            l(.topRow, .newKeys, "Index reach and ring finger", ["t", "o"], 15),
            l(.topRow, .review, "Review: the first top keys", [], 16),
            l(.topRow, .newKeys, "Inner reach and little finger", ["y", "p"], 16),
            l(.topRow, .newKeys, "Ring finger and little finger", ["w", "å"], 16),
            l(.topRow, .newKeys, "Top corner", ["q"], 16),
            l(.topRow, .review, "Review: top row", [], 18),
            l(.bottomRow, .newKeys, "Down with the index finger", ["n", "m"], 18),
            l(.bottomRow, .newKeys, "Index finger, down and in", ["v", "b"], 18),
            l(.bottomRow, .newKeys, "Middle fingers down", ["c", ","], 18),
            l(.bottomRow, .newKeys, "Ring fingers down", ["x", "."], 18),
            l(.bottomRow, .newKeys, "Little fingers down", ["z", "-"], 18),
            l(.bottomRow, .review, "Review: every letter", [], 20),
            l(.more, .capitals, "Capitals with Shift", [], 20),
            l(.more, .sentences, "Sentences", [], 20),
            l(.more, .numbers, "Numbers 1 to 5", ["1", "2", "3", "4", "5"], 18),
            l(.more, .numbers, "Numbers 6 to 0", ["6", "7", "8", "9", "0"], 18),
            l(.more, .symbols, "Question and exclamation", ["?", "!"], 20),
            l(.more, .symbols, "Colon, quotes and brackets", [":", ";", "\"", "(", ")"], 20),
            l(.more, .quotes, "Real text: quotes", [], 22),
            l(.more, .openings, "Real text: book openings", [], 22),
            l(.more, .test, "Final test", [], 25),
        ]
    }()

    public static func lesson(_ number: Int) -> Lesson? {
        lessons.first { $0.number == number }
    }

    /// Every character you know once a lesson is reached (its own new keys included), plus the space.
    public static func known(upTo number: Int) -> Set<String> {
        var s: Set<String> = [" "]
        for l in lessons where l.number <= number { s.formUnion(l.newKeys) }
        return s
    }

    /// The letters (not digits or signs) known by a lesson.
    public static func letters(upTo number: Int) -> Set<String> {
        known(upTo: number).filter { $0.first?.isLetter == true }
    }

    /// Stars for one try: one for the target speed at 95 %, two for +5 wpm at 97 %, three for +10 wpm at 98 %.
    public static func stars(wpm: Double, accuracy: Double, target: Int) -> Int {
        let t = Double(target)
        if wpm >= t + 10 && accuracy >= 0.98 { return 3 }
        if wpm >= t + 5 && accuracy >= 0.97 { return 2 }
        if wpm >= t && accuracy >= passAccuracy { return 1 }
        return 0
    }

    /// How many characters a lesson text has: short at the start, longer later.
    public static func length(for lesson: Lesson) -> Int {
        switch lesson.stage {
        case .homeRow: return 120
        case .topRow: return 160
        case .bottomRow: return 180
        case .more: return 200
        }
    }
}
