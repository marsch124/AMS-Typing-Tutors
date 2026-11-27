import Foundation

/// A quote or a book opening to type.
public struct Passage: Codable, Hashable, Identifiable, Sendable {
    public var text: String
    public var author: String
    public var title: String?
    public var year: Int?
    public var lang: String
    public var id: String { (title ?? "") + "|" + author + "|" + String(text.prefix(24)) }

    /// "— Selma Lagerlöf, Nils Holgerssons underbara resa (1906)"
    public var credit: String {
        var s = author
        if let t = title, !t.isEmpty { s += ", " + t }
        if let y = year { s += " (\(y))" }
        return s
    }

    private enum K: String, CodingKey { case text, author, title, year, lang }
    public init(text: String, author: String, title: String? = nil, year: Int? = nil, lang: String) {
        self.text = text; self.author = author; self.title = title; self.year = year; self.lang = lang
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        text = (try? c.decodeIfPresent(String.self, forKey: .text)) ?? ""
        author = (try? c.decodeIfPresent(String.self, forKey: .author)) ?? ""
        title = try? c.decodeIfPresent(String.self, forKey: .title)
        if let y = try? c.decodeIfPresent(Int.self, forKey: .year) { year = y }
        else if let ys = try? c.decodeIfPresent(String.self, forKey: .year) { year = Int(ys.prefix(4)) }
        lang = (try? c.decodeIfPresent(String.self, forKey: .lang)) ?? "en"
    }
}

/// The texts that come with the app: common words, quotes and book openings, in English and Swedish.
public struct TextLibrary: Sendable {
    public var words: [String: [String]]      // "en" / "sv" → most common first
    public var quotes: [Passage]
    public var openings: [Passage]

    public init(words: [String: [String]], quotes: [Passage], openings: [Passage]) {
        self.words = words; self.quotes = quotes; self.openings = openings
    }

    public static let shared: TextLibrary = load(bundle: .module)

    public static func load(bundle: Bundle) -> TextLibrary {
        func lines(_ name: String) -> [String] {
            guard let url = bundle.url(forResource: name, withExtension: "txt"),
                  let s = try? String(contentsOf: url, encoding: .utf8) else { return [] }
            return s.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
        }
        func passages(_ name: String) -> [Passage] {
            guard let url = bundle.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
            return ((try? JSONDecoder().decode([Passage].self, from: data)) ?? []).filter { !$0.text.isEmpty }
        }
        var en = lines("words-en"), sv = lines("words-sv")
        if en.isEmpty { en = fallbackEN }
        if sv.isEmpty { sv = fallbackSV }
        return TextLibrary(words: ["en": en, "sv": sv], quotes: passages("quotes"), openings: passages("openings"))
    }

    /// Words of the chosen languages, most common first, taking turns between the languages.
    public func pool(_ languages: [String], top: Int = 1000) -> [String] {
        let lists = languages.compactMap { words[$0] }.map { Array($0.prefix(top)) }
        var out: [String] = [], seen = Set<String>()
        let longest = lists.map(\.count).max() ?? 0
        for i in 0..<longest { for l in lists where i < l.count { if seen.insert(l[i]).inserted { out.append(l[i]) } } }
        return out
    }

    public func quotes(_ languages: [String]) -> [Passage] { quotes.filter { languages.contains($0.lang) } }
    public func openings(_ languages: [String]) -> [Passage] { openings.filter { languages.contains($0.lang) } }

    /// The daily challenge: one passage per day, the same all day, taking turns through quotes and openings.
    public func dailyPassage(on date: Date, languages: [String], calendar: Calendar = .current) -> Passage {
        let all = (quotes(languages) + openings(languages)).sorted { $0.id < $1.id }
        guard !all.isEmpty else { return Passage(text: "Practice makes progress.", author: "Proverb", lang: "en") }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        // A fixed stride through the list, so neighbouring days are far apart in the list.
        return all[(day * 7919) % all.count]
    }

    static let fallbackEN = "the of and to a in is you that it he was for on are as with his they at be this have from or one had by word but not what all were we when your can said there use an each which she do how their if will up other about out many then them these so some her would make like him into time has look two more write go see number no way could people my than first water been call who oil its now find long down day did get come made may part".split(separator: " ").map(String.init)
    static let fallbackSV = "och i att det som en på är av för med till den har de inte om ett han men var jag sig från vi så kan man när år säger hon under också efter eller nu sin där vid mot ska skulle kommer ut får finns vara hade alla andra mycket än här då sedan över bara in blir upp även vad få två vill ha många hur mer går sverige kronor detta nya procent skriver hans utan sägs dem första inför fick då dag".split(separator: " ").map(String.init)
}

/// Makes text typeable on a layout: curly quotes become straight, accents that have no key of their own
/// lose the accent (é → e on a Swedish keyboard), anything else without a key is left out.
public enum TextCleaner {
    public static func typeable(_ s: String, layout: KeyboardLayout) -> String {
        var out = ""
        for ch in s {
            var c = ch
            switch c {
            case "\u{2018}", "\u{2019}", "\u{201A}", "\u{2032}": c = "'"
            case "\u{201C}", "\u{201D}", "\u{201E}", "\u{00AB}", "\u{00BB}": c = "\""
            case "\u{2013}", "\u{2014}": c = "-"
            case "\u{2026}": out += "..."; continue
            case "\n", "\t", "\u{00A0}": c = " "
            default: break
            }
            if c == " " { if !out.hasSuffix(" ") && !out.isEmpty { out.append(" ") }; continue }
            if layout.stroke(for: c) != nil { out.append(c); continue }
            let folded = String(c).folding(options: [.diacriticInsensitive], locale: nil)
            if folded.count == 1, let f = folded.first, layout.stroke(for: f) != nil { out.append(f) }
        }
        return out.trimmingCharacters(in: .whitespaces)
    }
}

/// Makes the text for a lesson or a practice run. Lessons use real words built only from the letters you know,
/// with the new letters and your weakest keys coming up more often; when too few words fit, letter groups.
public struct TextMaker {
    public var library: TextLibrary
    public var languages: [String]
    public var layout: KeyboardLayout

    public init(library: TextLibrary = .shared, languages: [String], layout: KeyboardLayout) {
        self.library = library; self.languages = languages.isEmpty ? ["en"] : languages; self.layout = layout
    }

    /// The text for a lesson. `weak` are keys to bring up more often (from Statistics).
    public func lesson(_ lesson: Lesson, weak: [String] = [], rng: inout some RandomNumberGenerator) -> String {
        let length = Course.length(for: lesson)
        let letters = Course.letters(upTo: lesson.number)
        let fits = library.pool(languages).filter { w in w.count >= 2 && w.count <= 9 && w.allSatisfy { letters.contains(String($0)) } }
        let focus = Set(lesson.newKeys.filter { $0.first?.isLetter == true } + weak.filter { letters.contains($0) })
        switch lesson.kind {
        case .newKeys:
            let signs = lesson.newKeys.filter { $0.first?.isLetter != true }
            if signs.isEmpty {
                return mix(words: fits, focus: focus, letters: letters, length: length, groupShare: fits.count >= 12 ? 0.25 : 1, rng: &rng)
            }
            return punctuated(words: fits, focus: focus, signs: signs, length: length, rng: &rng)
        case .review:
            return mix(words: fits, focus: Set(weak), letters: letters, length: length, groupShare: fits.count >= 12 ? 0.1 : 1, rng: &rng)
        case .capitals:
            let ws = picks(fits, focus: [], count: 60, rng: &rng).map { Bool.random(using: &rng) ? capital($0) : $0 }
            return fill(ws, length: length)
        case .sentences:
            return sentences(fits, length: length, rng: &rng)
        case .numbers:
            let known = Course.known(upTo: lesson.number).filter { $0.first?.isNumber == true }
            var parts: [String] = []
            while parts.joined(separator: " ").count < length {
                if Bool.random(using: &rng), let w = fits.randomElement(using: &rng) { parts.append(w) }
                let n = Int.random(in: 1...4, using: &rng)
                let digits = (0..<n).map { _ in Bool.random(using: &rng) ? lesson.newKeys.randomElement(using: &rng)! : (known.randomElement(using: &rng) ?? "1") }
                parts.append(digits.joined())
            }
            return fill(parts, length: length)
        case .symbols:
            return punctuated(words: fits, focus: [], signs: Array(Course.known(upTo: lesson.number).filter { "?!:;\"()".contains($0) }), length: length, rng: &rng)
        case .quotes:
            return clean(passages(library.quotes(languages), minLength: length, rng: &rng))
        case .openings:
            return clean(library.openings(languages).randomElement(using: &rng)?.text ?? passages(library.quotes(languages), minLength: length, rng: &rng))
        case .test:
            return commonWords(count: 80, top: 300, rng: &rng)
        }
    }

    /// Random common words — Practice and the Arcade.
    public func commonWords(count: Int, top: Int = 200, rng: inout some RandomNumberGenerator) -> String {
        let p = Array(library.pool(languages, top: top))
        guard !p.isEmpty else { return "" }
        var out: [String] = []
        for _ in 0..<count {
            var w = p.randomElement(using: &rng)!
            if w == out.last { w = p.randomElement(using: &rng)! }
            out.append(w)
        }
        return clean(out.joined(separator: " "))
    }

    /// Words full of your weakest keys.
    public func weakKeys(_ weak: [String], count: Int, rng: inout some RandomNumberGenerator) -> String {
        let pool = library.pool(languages)
        let hits = pool.filter { w in weak.contains { w.contains($0) } }
        guard hits.count >= 5 else { return commonWords(count: count, rng: &rng) }
        return clean(picks(hits, focus: Set(weak), count: count, rng: &rng).joined(separator: " "))
    }

    /// Passages one after another until there is enough text.
    public func passages(_ list: [Passage], minLength: Int, rng: inout some RandomNumberGenerator) -> String {
        guard !list.isEmpty else { return commonWords(count: 40, rng: &rng) }
        var out: [String] = []
        var left = list.shuffled(using: &rng)
        while out.joined(separator: " ").count < minLength, let p = left.popLast() { out.append(p.text) }
        return out.joined(separator: " ")
    }

    public func clean(_ s: String) -> String { TextCleaner.typeable(s, layout: layout) }

    // MARK: Building blocks

    func capital(_ w: String) -> String { w.prefix(1).uppercased() + w.dropFirst() }

    func fill(_ parts: [String], length: Int) -> String {
        var out = ""
        for p in parts {
            if out.count >= length { break }
            out += (out.isEmpty ? "" : " ") + p
        }
        return out
    }

    /// Words picked at random, three times as often when they hold a focus key, never the same twice in a row.
    func picks(_ words: [String], focus: Set<String>, count: Int, rng: inout some RandomNumberGenerator) -> [String] {
        guard !words.isEmpty else { return [] }
        let weights = words.map { w in 1.0 + 3.0 * Double(w.filter { focus.contains(String($0)) }.count) }
        let total = weights.reduce(0, +)
        var out: [String] = []
        while out.count < count {
            var r = Double.random(in: 0..<total, using: &rng)
            var i = 0
            while i < words.count - 1 && r >= weights[i] { r -= weights[i]; i += 1 }
            if words.count > 1 && words[i] == out.last { continue }
            out.append(words[i])
        }
        return out
    }

    /// Letter groups like "fjf jjf fdk": the new letters twice as often.
    func groups(letters: Set<String>, focus: Set<String>, count: Int, rng: inout some RandomNumberGenerator) -> [String] {
        let ls = Array(letters.subtracting([" "])).sorted()
        let bag = ls + Array(focus.intersection(letters)) + Array(focus.intersection(letters))
        guard !bag.isEmpty else { return [] }
        return (0..<count).map { _ in
            (0..<Int.random(in: 2...4, using: &rng)).map { _ in bag.randomElement(using: &rng)! }.joined()
        }
    }

    func mix(words: [String], focus: Set<String>, letters: Set<String>, length: Int, groupShare: Double, rng: inout some RandomNumberGenerator) -> String {
        var parts: [String] = []
        let ws = picks(words, focus: focus, count: 80, rng: &rng)
        var wi = 0
        while parts.joined(separator: " ").count < length {
            if words.isEmpty || Double.random(in: 0..<1, using: &rng) < groupShare {
                parts += groups(letters: letters, focus: focus, count: 1, rng: &rng)
            } else if wi < ws.count {
                parts.append(ws[wi]); wi += 1
            } else { wi = 0 }
        }
        return clean(fill(parts, length: length))
    }

    func punctuated(words: [String], focus: Set<String>, signs: [String], length: Int, rng: inout some RandomNumberGenerator) -> String {
        let ws = picks(words, focus: focus, count: 60, rng: &rng)
        var parts: [String] = []
        for w in ws {
            guard parts.joined(separator: " ").count < length else { break }
            guard let s = signs.randomElement(using: &rng), Double.random(in: 0..<1, using: &rng) < 0.6 else { parts.append(w); continue }
            switch s {
            case "(", ")": parts.append("(" + w + ")")
            case "\"": parts.append("\"" + w + "\"")
            case "-": parts.append(w + "-" + (ws.randomElement(using: &rng) ?? w))
            default: parts.append(w + s)
            }
        }
        return clean(fill(parts, length: length))
    }

    func sentences(_ words: [String], length: Int, rng: inout some RandomNumberGenerator) -> String {
        var out: [String] = []
        let ws = picks(words, focus: [], count: 120, rng: &rng)
        var i = 0
        while out.joined(separator: " ").count < length, i < ws.count {
            let n = Int.random(in: 3...7, using: &rng)
            var s = Array(ws[i..<min(ws.count, i + n)]); i += n
            guard !s.isEmpty else { break }
            s[0] = capital(s[0])
            if s.count > 4, Bool.random(using: &rng) { s[2] += "," }
            out.append(s.joined(separator: " ") + ".")
        }
        return clean(out.joined(separator: " "))
    }
}
