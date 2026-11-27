import AppKit
import SwiftUI
import TypingCore

/// Anything on screen that wants the keys (a typing screen, the Falling words game).
@MainActor
protocol KeyTaker: AnyObject {
    /// Return true when the key was used (it then makes no system beep).
    func take(chars: String, code: UInt16, time: Double) -> Bool
    func stop()
}

/// Sends key presses to the screen that is typing, before anything else in the app sees them.
@MainActor
final class KeyInput {
    private var monitor: Any?
    weak var model: AppModel?

    init(model: AppModel) {
        self.model = model
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, let m = self.model, let taker = m.taker else { return e }
            // Menu shortcuts (⌘…, ⌃…) and keys typed into a sheet go their normal way.
            if !e.modifierFlags.intersection([.command, .control]).isEmpty { return e }
            if let w = e.window, w.attachedSheet != nil || w.isSheet { return e }
            let chars = e.characters ?? ""
            return taker.take(chars: chars, code: e.keyCode, time: e.timestamp) ? nil : e
        }
    }
}

/// What a typing screen is for.
enum SessionKind {
    case lesson(Lesson)
    case practice(PracticeSource)
    case ghost(track: Int, passage: Passage)
    case daily(Passage)
    case sprint

    var mode: RunMode {
        switch self {
        case .lesson: return .lesson
        case .practice: return .practice
        case .ghost: return .ghost
        case .daily: return .daily
        case .sprint: return .sprint
        }
    }

    var part: Part {
        switch self {
        case .lesson: return .learn
        case .practice: return .practice
        default: return .arcade
        }
    }
}

/// What a finished run showed.
struct SessionResult {
    var record: RunRecord
    var news: RunNews
    var slowKeys: [(key: String, stat: KeyStat)]
    var ghostBeaten: Bool?
}

/// One typing screen's run: the text, the keys, the live numbers, the sounds and the end.
@MainActor @Observable
final class TypingSession: KeyTaker {
    let kind: SessionKind
    private(set) var text = ""
    private(set) var run = TypingRun(text: "")
    /// Seconds since the first key, updated while the run goes.
    private(set) var now: Double = 0
    private(set) var result: SessionResult?
    private(set) var pressed: UInt16?
    private(set) var wrong: UInt16?
    /// True while you type (a key within the last 2 s): the extras fade.
    private(set) var isTyping = false
    private(set) var sprint = SprintScore()
    private(set) var ghostTimes: [Double]?
    /// Seconds a timed run lasts, or nil when the text is the end.
    let timeLimit: Double?

    private weak var model: AppModel?
    private var timer: Timer?
    private var lastKey: Double = 0
    private var wordStart = 0
    private var flashToken = 0

    init(kind: SessionKind, model: AppModel) {
        self.kind = kind
        self.model = model
        switch kind {
        case .practice: timeLimit = Double(model.settings.practiceSeconds)
        case .sprint: timeLimit = SprintScore.seconds
        default: timeLimit = nil
        }
        restart(newText: true)
    }

    var lesson: Lesson? { if case .lesson(let l) = kind { return l }; return nil }
    var passage: Passage? {
        switch kind {
        case .ghost(_, let p), .daily(let p): return p
        default: return nil
        }
    }
    var isRunning: Bool { run.start != nil && result == nil }
    var secondsLeft: Double? { timeLimit.map { max(0, $0 - now) } }
    /// Speed so far: while the run goes, over the time since the first key; after it, over the run itself.
    var liveWPM: Double {
        guard let start = run.start else { return 0 }
        if let r = result { return r.record.wpm }
        return run.wpm(now: start + now)
    }
    var ghostPosition: Int? {
        guard case .ghost = kind else { return nil }
        return Ghost.position(times: ghostTimes, seconds: now, length: run.target.count, pace: 25)
    }
    var ghostKey: String? { if case .ghost(let n, _) = kind { return "track-\(n)" }; return nil }

    // MARK: Starting

    func restart(newText: Bool) {
        timer?.invalidate(); timer = nil
        if newText || text.isEmpty { text = makeText() }
        run = TypingRun(text: text)
        now = 0; result = nil; pressed = nil; wrong = nil; isTyping = false
        sprint = SprintScore(); wordStart = 0
        if let key = ghostKey { ghostTimes = model?.progress.ghosts[key] }
    }

    private func makeText() -> String {
        guard let model else { return "" }
        var rng = SeededRandom(seed: model.pictureMode || model.testMode ? 4 : UInt64.random(in: 1...UInt64.max))
        let maker = model.maker
        switch kind {
        case .lesson(let l): return maker.lesson(l, weak: model.weakKeys, rng: &rng)
        case .practice(let s):
            let need = Int((timeLimit ?? 60) * 12) + 200        // more than anyone types in the time
            switch s {
            case .words: return maker.commonWords(count: need / 5, rng: &rng)
            case .quotes: return maker.clean(maker.passages(model.progress.settings.languages.flatMap { TextLibrary.shared.quotes([$0]) }, minLength: need, rng: &rng))
            case .openings: return maker.clean(maker.passages(TextLibrary.shared.openings(model.progress.settings.languages), minLength: need, rng: &rng))
            case .weakKeys: return maker.weakKeys(model.weakKeys, count: need / 5, rng: &rng)
            }
        case .ghost(_, let p), .daily(let p): return maker.clean(p.text)
        case .sprint: return maker.commonWords(count: 160, top: 150, rng: &rng)
        }
    }

    func stop() { timer?.invalidate(); timer = nil }

    /// Picture mode: types `typed` (with one wrong key before place `mistakeAt`) as if it took `seconds`, then holds still.
    func pictureTyping(_ typed: String, mistakeAt: Int?, seconds: Double) {
        let chars = Array(typed)
        let step = seconds / Double(max(1, chars.count))
        for (i, ch) in chars.enumerated() {
            if i == mistakeAt { _ = take(chars: "x", code: 7, time: 1000 + Double(i) * step) }
            _ = take(chars: String(ch), code: 0, time: 1000 + Double(i) * step + 0.01)
        }
        stop()
        now = seconds
        isTyping = false
        pressed = nil; wrong = nil
    }

    // MARK: Keys

    func take(chars: String, code: UInt16, time: Double) -> Bool {
        if code == 53 { restart(newText: false); return true }             // Esc: start again, same text
        if code == 48 { restart(newText: true); return true }              // Tab: a new text
        if result != nil {
            if code == 36 || code == 76 { model?.nextAfter(self) }         // Return: go on
            return true
        }
        let typed = chars.replacingOccurrences(of: "\r", with: "")
        guard !typed.isEmpty else { return true }                            // a dead key on its own: wait for the letter
        for ch in typed { press(ch, code: code, time: time) }
        return true
    }

    private func press(_ ch: Character, code: UInt16, time: Double) {
        guard result == nil else { return }
        let firstKey = run.start == nil
        let outcome = run.type(ch, at: time)
        lastKey = time
        isTyping = true
        if firstKey { startTimer() }
        switch outcome {
        case .correct, .finished:
            model?.sound.key(space: ch == " ")
            flash(code, wrongKey: false)
            if case .sprint = kind, ch == " " || outcome == .finished { wordDone() }
            if outcome == .finished { finish() }
        case .wrong:
            model?.sound.mistake()
            flash(code, wrongKey: true)
            if case .sprint = kind { sprint.mistake() }
        case .ignored: break
        }
    }

    private func wordDone() {
        let end = run.position
        let word = String(run.target[wordStart..<end]).trimmingCharacters(in: .whitespaces)
        if !word.isEmpty { sprint.wordDone(word) }
        wordStart = end
    }

    private func flash(_ code: UInt16, wrongKey: Bool) {
        flashToken += 1
        let token = flashToken
        if wrongKey { wrong = code; pressed = nil } else { pressed = code; wrong = nil }
        DispatchQueue.main.asyncAfter(deadline: .now() + (wrongKey ? 0.25 : 0.12)) { [weak self] in
            guard let self, self.flashToken == token else { return }
            self.pressed = nil; self.wrong = nil
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        guard let start = run.start, result == nil else { return }
        let t = ProcessInfo.processInfo.systemUptime
        now = t - start
        if isTyping && t - lastKey > 2 { isTyping = false }
        if let limit = timeLimit, now >= limit { now = limit; finish() }
    }

    // MARK: The end

    private func finish() {
        guard result == nil, let model else { return }
        timer?.invalidate(); timer = nil
        isTyping = false
        let timed = timeLimit != nil
        let seconds = timed ? min(now, timeLimit!) : run.elapsed()
        let wpm = timed ? (seconds > 0 ? Double(run.position) / 5 / (seconds / 60) : 0) : run.wpm()
        let acc = run.accuracy
        var stars: Int?
        var detail = kind.mode.title
        var lessonNumber: Int?
        switch kind {
        case .lesson(let l):
            stars = Course.stars(wpm: wpm, accuracy: acc, target: l.targetWPM)
            detail = "Lesson \(l.number)"
            lessonNumber = l.number
        case .practice(let s): detail = s.title
        default: break
        }
        var record = RunRecord(date: Date(), mode: kind.mode, detail: detail, lesson: lessonNumber, wpm: wpm, accuracy: acc,
                               seconds: seconds, chars: run.position, mistakes: run.wrongPresses, stars: stars,
                               score: { if case .sprint = kind { return sprint.points }; return nil }(),
                               series: run.speedSeries())
        if run.position < 5 { record.chars = run.position }
        // Ghost race: a faster finish becomes the new ghost.
        var ghostBeaten: Bool?
        if case .ghost = kind, let key = ghostKey, run.isFinished {
            let mine = run.times.last ?? .infinity
            let theirs = ghostTimes?.last ?? (Double(run.target.count) / (25 * 5 / 60))
            ghostBeaten = mine < theirs
            if ghostTimes == nil || mine < (ghostTimes?.last ?? .infinity) { model.progress.ghosts[key] = run.times }
        }
        if case .sprint = kind, sprint.points > (model.progress.arcadeBest["sprint"] ?? 0) {
            model.progress.arcadeBest["sprint"] = sprint.points
        }
        let news = run.position >= 5 ? model.record(run, record) : RunNews()
        // The keys that were slowest or missed in this run, from the updated numbers.
        let used = Set(run.target.prefix(run.position).map { String($0).lowercased() }).filter { $0.first?.isLetter == true }
        func weight(_ s: KeyStat) -> Double { s.recentMissRate * 4 - s.wpm / 100 }
        var slow: [(key: String, stat: KeyStat)] = []
        for k in used { if let st = model.progress.keys[k] { slow.append((key: k, stat: st)) } }
        slow.sort { weight($0.stat) > weight($1.stat) }
        result = SessionResult(record: record, news: news, slowKeys: Array(slow.prefix(3)), ghostBeaten: ghostBeaten)
        if news.personalBest || ghostBeaten == true { model.sound.record() }
        else if news.newStars > 0 { model.sound.star() }
        else { model.sound.success() }
    }
}

extension AppModel {
    /// The keys go to whatever typing screen is open.
    var taker: KeyTaker? { session ?? falling }

    /// After a finished run, Return goes on: the next lesson once this one has a star, else the same again with
    /// a fresh text; in Practice and the Arcade, a new run.
    func nextAfter(_ s: TypingSession) {
        if let l = s.lesson, progress.best(l.number).stars > 0, let next = Course.lesson(l.number + 1) {
            start(.lesson(next.number))
        } else {
            s.restart(newText: true)
        }
    }

    /// Opens a typing screen.
    func start(_ screen: Screen) {
        session?.stop(); session = nil
        falling?.stop(); falling = nil
        self.screen = screen
        switch screen {
        case .lesson(let n): if let l = Course.lesson(n) { session = TypingSession(kind: .lesson(l), model: self) }
        case .practice(let s): session = TypingSession(kind: .practice(s), model: self)
        case .ghost(let n):
            let tracks = Ghost.tracks(.shared, languages: progress.settings.languages)
            if !tracks.isEmpty { session = TypingSession(kind: .ghost(track: n, passage: tracks[n % tracks.count]), model: self) }
        case .daily: session = TypingSession(kind: .daily(TextLibrary.shared.dailyPassage(on: Date(), languages: progress.settings.languages)), model: self)
        case .sprint: session = TypingSession(kind: .sprint, model: self)
        case .falling: falling = FallingSession(model: self)
        }
    }
}
