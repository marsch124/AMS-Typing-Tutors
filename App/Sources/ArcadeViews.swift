import SwiftUI
import TypingCore
import AMSIcons

/// A burst of many-coloured paper bits for a record — about a second and a half, then gone.
struct ConfettiView: View {
    @State private var start = Date()
    private let bits: [(x: Double, vx: Double, vy: Double, spin: Double, colour: Color, w: Double)] = (0..<90).map { _ in
        (Double.random(in: 0.3...0.7), Double.random(in: -260...260), Double.random(in: -520 ... -220),
         Double.random(in: -8...8),
         [0xF2762E, 0x2F6FEB, 0x2FA84F, 0x9B4DDB, 0xD6409F, 0xE0A800, 0x6E56CF].map { Color(hex: UInt32($0)) }.randomElement()!,
         Double.random(in: 5...9))
    }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(start)
            Canvas { ctx, size in
                guard t < 1.8 else { return }
                for b in bits {
                    let x = b.x * size.width + b.vx * t
                    let y = size.height * 0.45 + b.vy * t + 520 * t * t
                    var c = ctx
                    c.opacity = max(0, 1 - t / 1.8)
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(b.spin * t))
                    c.fill(Path(CGRect(x: -b.w / 2, y: -b.w / 4, width: b.w, height: b.w / 2)), with: .color(b.colour))
                }
            }
        }
    }
}

// MARK: Falling words

/// The Falling words game while it is open: the rules live in `FallingGame`, this drives the clock and sound.
@MainActor @Observable
final class FallingSession: KeyTaker {
    private(set) var game: FallingGame
    private(set) var started = false
    private(set) var newBest = false
    private weak var model: AppModel?
    private var timer: Timer?
    private var last = ProcessInfo.processInfo.systemUptime

    init(model: AppModel) {
        self.model = model
        game = FallingGame(words: Self.words(model), seed: UInt64.random(in: 1...UInt64.max))
    }

    static func words(_ m: AppModel) -> [String] {
        TextLibrary.shared.pool(m.progress.settings.languages, top: 400)
            .filter { w in w.count >= 3 && w.count <= 9 && w.allSatisfy { m.layout.stroke(for: $0) != nil } }
    }

    func begin() {
        guard let model else { return }
        game = FallingGame(words: Self.words(model), seed: UInt64.random(in: 1...UInt64.max))
        started = true; newBest = false
        last = ProcessInfo.processInfo.systemUptime
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let lives = game.lives
        game.tick(min(0.1, now - last))
        last = now
        if game.lives < lives { model?.sound.mistake() }
        if game.isOver { end() }
    }

    private func end() {
        timer?.invalidate(); timer = nil
        guard let model, started else { return }
        started = false
        let minutes = max(game.elapsed, 1) / 60
        let rec = RunRecord(date: Date(), mode: .falling, detail: "Falling words", wpm: Double(game.typedChars) / 5 / minutes,
                            accuracy: game.accuracy, seconds: game.elapsed, chars: game.typedChars, mistakes: game.mistakes, score: game.score)
        if game.score > (model.progress.arcadeBest["falling"] ?? 0) {
            newBest = (model.progress.arcadeBest["falling"] ?? 0) > 0
            model.progress.arcadeBest["falling"] = game.score
        }
        if game.typedChars > 0 { _ = model.record(TypingRun(text: ""), rec) }
        if newBest { model.sound.record() } else { model.sound.success() }
    }

    func stop() { timer?.invalidate(); timer = nil }

    /// Picture mode: a game a few seconds in, one word half typed.
    func pictureGame() {
        begin(); stop()
        for _ in 0..<40 { game.tick(0.25) }
        if let w = game.words.max(by: { $0.y < $1.y }) { for ch in w.text.prefix(2) { _ = game.type(ch) } }
    }

    func take(chars: String, code: UInt16, time: Double) -> Bool {
        if code == 53 { stop(); begin(); return true }                       // Esc: new game
        if !started { if code == 36 || code == 76 || code == 49 { begin() }; return true }
        for ch in chars {
            switch game.type(ch) {
            case .correct: model?.sound.key()
            case .finished: model?.sound.key(); model?.sound.star()
            case .wrong: model?.sound.mistake()
            case .ignored: break
            }
        }
        return true
    }
}

struct FallingWordsView: View {
    @Environment(AppModel.self) private var model
    let session: FallingSession
    private let part = Part.arcade

    var body: some View {
        VStack(spacing: 10) {
            HeadCard(colour: part.colour, kicker: "Arcade · Falling words", title: "Type each word before it lands") {
                Button { model.close() } label: { HStack(spacing: 4) { AppMarkView(.back, size: 13); Text("Arcade") } }
                    .buttonStyle(ChipButtonStyle(colour: .white))
                    .accessibilityIdentifier("backButton")
            }
            HStack(spacing: 8) {
                StatTile(name: "Points", value: "\(session.game.score)", colour: part.colour, filled: true, id: "fallingPoints")
                StatTile(name: "Level", value: "\(session.game.level)", colour: Color(hex: 0x2F6FEB), id: "fallingLevel")
                StatTile(name: "Lives", value: String(repeating: "●", count: session.game.lives) + String(repeating: "○", count: 3 - session.game.lives),
                         colour: Color(hex: 0xF2762E), id: "fallingLives")
                StatTile(name: "Your best", value: "\(model.progress.arcadeBest["falling"] ?? 0)", colour: Color(hex: 0xD6409F), id: "fallingBest")
            }
            GeometryReader { g in
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(part.colour.opacity(0.06))
                    Rectangle().fill(Color.mistake.opacity(0.35)).frame(height: 2).offset(y: g.size.height - 2)
                    ForEach(session.game.words) { w in
                        word(w)
                            .position(x: w.x * g.size.width, y: 20 + w.y * (g.size.height - 40))
                    }
                    if !session.started {
                        startPanel.frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .frame(minHeight: 380)
            Text("Type the first letter of a word to pick it (the lowest first) · Esc = new game")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .pageBackground(part)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fallingScreen")
    }

    private func word(_ w: FallingGame.Word) -> some View {
        let active = session.game.activeID == w.id
        let chars = Array(w.text)
        return HStack(spacing: 0) {
            Text(String(chars.prefix(w.typed))).foregroundStyle(part.colour)
            Text(String(chars.dropFirst(w.typed))).foregroundStyle(.primary)
        }
        .font(.system(size: 20, weight: active ? .bold : .medium, design: .monospaced))
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(active ? part.colour.opacity(0.18) : Color.primary.opacity(0.05), in: Capsule())
        .overlay(Capsule().stroke(w.y > 0.75 ? Color.mistake.opacity(0.6) : Color.clear, lineWidth: 1.5))
    }

    private var startPanel: some View {
        VStack(spacing: 8) {
            if session.game.elapsed > 0 {
                Text(session.newBest ? "New best: \(session.game.score) points!" : "Game over · \(session.game.score) points")
                    .font(.title2.weight(.bold))
                Text("\(session.game.cleared) words · level \(session.game.level) · \(session.game.accuracy.percentText) accuracy")
                    .font(.callout).foregroundStyle(.secondary)
            } else {
                Text("Words drift down. Type each one before it reaches the line.").font(.title3.weight(.semibold))
                Text("Three lives. Every 8 words the level goes up and the words fall faster.").font(.callout).foregroundStyle(.secondary)
            }
            Button { session.begin() } label: { Text(session.game.elapsed > 0 ? "Play again (Return)" : "Start (Return)") }
                .buttonStyle(MainButtonStyle(colour: part.colour))
                .accessibilityIdentifier("fallingStart")
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .overlay { if session.newBest && !model.pictureMode { ConfettiView().allowsHitTesting(false) } }
    }
}

// MARK: The Arcade page

struct ArcadeView: View {
    @Environment(AppModel.self) private var model
    private let part = Part.arcade

    var body: some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 10) {
                HeadCard(colour: part.colour, kicker: "Arcade", title: "Play with your typing", subtitle: "Four games — each one counts towards today's goal.") { EmptyView() }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    game("Ghost race", colour: Color(hex: 0x6E56CF), mark: AnyView(AppMarkView(.typingGhost, size: 22)),
                         line: "Race a faint ghost of your own best run on the same text.", best: ghostBest, id: "arcadeGhost") {
                        model.start(.ghost(nextTrack))
                    }
                    game("Falling words", colour: Color(hex: 0x2F6FEB), mark: AnyView(AppMarkView(.arrowDown, size: 22)),
                         line: "Words drift down — type each before it lands. Faster every level.",
                         best: (model.progress.arcadeBest["falling"]).map { "Best \($0) points" }, id: "arcadeFalling") {
                        model.start(.falling)
                    }
                    game("Daily challenge", colour: Color(hex: 0xF2762E), mark: AnyView(AppMarkView(.calendar, size: 22)),
                         line: "One new text a day, the same all day. Beat your morning score tonight.", best: dailyBest, id: "arcadeDaily") {
                        model.start(.daily)
                    }
                    game("Word sprint", colour: Color(hex: 0xD6409F), mark: AnyView(IconMark(.hand("stopwatch"), size: 22)),
                         line: "60 seconds of words. Clean words grow a combo up to ×3.",
                         best: (model.progress.arcadeBest["sprint"]).map { "Best \($0) points" }, id: "arcadeSprint") {
                        model.start(.sprint)
                    }
                }
            }
            .padding(14)
        }
        .pageBackground(part)
    }

    private var nextTrack: Int {
        let tracks = Ghost.tracks(.shared, languages: model.progress.settings.languages)
        return tracks.indices.first { model.progress.ghosts["track-\($0)"] == nil } ?? Int.random(in: 0..<max(1, tracks.count))
    }

    private var ghostBest: String? {
        let n = model.progress.ghosts.count
        return n == 0 ? nil : "\(n) track\(n == 1 ? "" : "s") with your ghost"
    }

    private var dailyBest: String? {
        let today = model.progress.runs.filter { $0.mode == .daily && Calendar.current.isDateInToday($0.date) }.map(\.wpm)
        return today.isEmpty ? nil : "Today: best \(today.max()!.wpmText) wpm in \(today.count) tr\(today.count == 1 ? "y" : "ies")"
    }

    private func game(_ title: String, colour: Color, mark: AnyView, line: String, best: String?, id: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                mark.foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(colour, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(title).font(.title3.weight(.bold)).foregroundStyle(colour)
            }
            Text(line).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Text(best ?? "Not played yet").font(.caption.weight(.semibold)).foregroundStyle(colour)
            Button(action: action) { Text("Play") }
                .buttonStyle(MainButtonStyle(colour: colour))
                .accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(colour.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
