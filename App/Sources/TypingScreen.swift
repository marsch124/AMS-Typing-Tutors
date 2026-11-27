import SwiftUI
import Charts
import TypingCore
import AMSIcons

/// The typing screen of lessons, practice and three Arcade games: lesson card, live tiles, the text,
/// the keyboard and the hands. While you type, the card and tiles fade so only text and keys stand out.
struct TypingScreen: View {
    @Environment(AppModel.self) private var model
    let session: TypingSession

    private var part: Part { session.kind.part }
    private var faded: Bool { session.isTyping && model.settings.fadeWhileTyping }
    private var nextStroke: KeyStroke? { session.run.expected.flatMap { model.layout.stroke(for: $0) } }

    var body: some View {
        VStack(spacing: 10) {
            head.opacity(faded ? 0.35 : 1)
            tiles.opacity(faded ? 0.35 : 1)
            ZStack {
                VStack(spacing: 10) {
                    textCard
                    KeyboardView(layout: model.layout, style: .guide(next: session.result == nil ? nextStroke : nil,
                                                                      known: knownKeys, new: newKeys,
                                                                      pressed: session.pressed, wrong: session.wrong))
                        .frame(maxWidth: 720)
                    if model.settings.showHands {
                        HandsView(active: activeFingers, height: 86)
                    }
                    hint
                }
                .blur(radius: session.result == nil ? 0 : 3)
                .opacity(session.result == nil ? 1 : 0.4)
                if let r = session.result {
                    ResultCard(session: session, result: r, part: part)
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .animation(.easeInOut(duration: 0.35), value: faded)
        .animation(.spring(duration: 0.3), value: session.result == nil)
        .pageBackground(part)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("typingScreen")
    }

    // MARK: Head card

    private var head: some View {
        HeadCard(colour: part.colour, kicker: kicker, title: title) {
            if let l = session.lesson {
                HStack(spacing: 4) {
                    ForEach(lessonChips(l), id: \.self) { k in
                        let isNew = l.newKeys.contains(k)
                        KeyChip(text: k.uppercased(), colour: .white, filled: isNew, size: 24, textColour: isNew ? part.colour : .white)
                    }
                }
            }
            Button { model.close() } label: {
                HStack(spacing: 4) { AppMarkView(.back, size: 13); Text(backTitle) }
            }
            .buttonStyle(ChipButtonStyle(colour: .white))
            .accessibilityIdentifier("backButton")
        }
    }

    private var kicker: String {
        switch session.kind {
        case .lesson(let l): return "Lesson \(l.number) of \(Course.lessons.count) · \(l.stage.title)"
        case .practice: return "Practice · \(Int(session.timeLimit ?? 60)) seconds"
        case .ghost(let n, _): return "Arcade · Ghost race · track \(n + 1)"
        case .daily: return "Arcade · Daily challenge · " + Date().formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .sprint: return "Arcade · Word sprint · 60 seconds"
        }
    }

    private var title: String {
        switch session.kind {
        case .lesson(let l): return l.headline
        case .practice(let s): return s.title
        case .ghost: return session.ghostTimes == nil ? "Race the pace ghost (25 wpm)" : "Race your best run"
        case .daily: return "Today's text — the same all day"
        case .sprint: return "As many words as you can"
        }
    }

    private var backTitle: String {
        switch session.kind {
        case .lesson: return "Course"
        case .practice: return "Practice"
        default: return "Arcade"
        }
    }

    private func lessonChips(_ l: Lesson) -> [String] {
        let known = Course.known(upTo: l.number).filter { $0 != " " }
        let old = known.subtracting(l.newKeys).sorted()
        let shown = old.count > 10 ? Array(old.suffix(8)) : old
        return shown + l.newKeys
    }

    private var knownKeys: Set<String>? {
        guard let l = session.lesson, l.stage != .more else { return nil }
        return Course.known(upTo: l.number)
    }
    private var newKeys: Set<String> { Set(session.lesson?.newKeys ?? []) }

    // MARK: Tiles

    private var tiles: some View {
        HStack(spacing: 8) {
            StatTile(name: "Speed", value: session.liveWPM.wpmText, unit: "wpm", colour: part.colour, filled: true, id: "liveSpeed")
            StatTile(name: "Accuracy", value: session.run.accuracy.percentText, colour: Color(hex: 0x2FA84F), id: "liveAccuracy")
            if let left = session.secondsLeft {
                StatTile(name: "Time left", value: clock(left), colour: Color(hex: 0xF08A24), id: "liveTime")
            } else {
                StatTile(name: "Time", value: clock(session.now), colour: Color(hex: 0xF08A24), id: "liveTime")
            }
            switch session.kind {
            case .lesson(let l):
                masteryTile(l)
            case .sprint:
                StatTile(name: "Points", value: "\(session.sprint.points)", unit: String(format: "×%.1f", session.sprint.multiplier),
                         colour: Color(hex: 0x9B4DDB), id: "livePoints")
            case .ghost:
                let ahead = session.run.position - (session.ghostPosition ?? 0)
                StatTile(name: "Ghost", value: ahead >= 0 ? "+\(ahead)" : "\(ahead)", unit: "letters",
                         colour: Color(hex: 0x6E56CF), id: "liveGhost")
            case .daily:
                StatTile(name: "Best today", value: bestToday, unit: "wpm", colour: Color(hex: 0x6E56CF), id: "liveBestToday")
            case .practice:
                StatTile(name: "Your best", value: model.progress.bestWPM(.practice).wpmText, unit: "wpm", colour: Color(hex: 0x6E56CF), id: "liveBest")
            }
        }
    }

    private func masteryTile(_ l: Lesson) -> some View {
        let keys = l.newKeys.isEmpty ? model.weakKeys : l.newKeys
        let m = keys.isEmpty ? 0 : keys.map { model.progress.keys[$0]?.mastery(target: Double(l.targetWPM)) ?? 0 }.reduce(0, +) / Double(keys.count)
        let name = l.newKeys.isEmpty ? "Weak keys learnt" : keys.map { $0.uppercased() }.joined(separator: " ") + " learnt"
        return VStack(alignment: .leading, spacing: 3) {
            Text(name.uppercased()).font(.caption2.weight(.bold)).tracking(0.5).opacity(0.85).lineLimit(1)
            HStack(spacing: 6) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(hex: 0x9B4DDB).opacity(0.2))
                        Capsule().fill(Color(hex: 0x9B4DDB)).frame(width: max(6, g.size.width * m))
                    }
                }.frame(height: 7)
                Text(m.percentText).font(.callout.weight(.bold)).monospacedDigit()
            }
        }
        .foregroundStyle(Color(hex: 0x9B4DDB))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Color(hex: 0x9B4DDB).opacity(0.13), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("liveMastery")
    }

    private var bestToday: String {
        let cal = Calendar.current
        let b = model.progress.runs.filter { $0.mode == .daily && cal.isDateInToday($0.date) }.map(\.wpm).max() ?? 0
        return b > 0 ? b.wpmText : "–"
    }

    private func clock(_ s: Double) -> String {
        let t = Int(s.rounded(.down))
        return String(format: "%d:%02d", t / 60, t % 60)
    }

    // MARK: Text, hint

    private var textCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                TypingStage(run: session.run, layout: model.layout, ghost: session.ghostPosition,
                            fontSize: 24, onLineChange: { _ in model.sound.lineEnd() })
                if session.run.start == nil && session.result == nil {
                    Text("Start typing — the clock starts with your first key")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(part.colour.opacity(0.15), in: Capsule())
                        .foregroundStyle(part.colour)
                        .offset(y: -22)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            if let p = session.passage {
                Text("— " + p.credit).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(part.colour.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(part.colour.opacity(0.18), lineWidth: 1))
    }

    private var activeFingers: Set<Finger> {
        guard session.result == nil, let s = nextStroke else { return [] }
        var f: Set<Finger> = [s.finger]
        if let sf = s.shiftFinger { f.insert(sf) }
        return f
    }

    private var hint: some View {
        HStack(spacing: 6) {
            if let s = nextStroke, session.result == nil {
                Circle().fill(s.finger.colour).frame(width: 10, height: 10)
                Text(keyName(s) + " — " + s.finger.name + (s.shift ? ", Shift with the " + (s.shiftFinger?.name ?? "") : ""))
                    .font(.callout.weight(.semibold))
                Text("·").foregroundStyle(.secondary)
            }
            Text("Esc = start again · Tab = new text").font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityIdentifier("fingerHint")
    }

    private func keyName(_ s: KeyStroke) -> String {
        guard let ch = session.run.expected else { return "" }
        if ch == " " { return "Space" }
        return String(ch)
    }
}

/// The card after a run: speed, accuracy, stars or points, the speed over the run, the slowest keys, and what next.
struct ResultCard: View {
    @Environment(AppModel.self) private var model
    let session: TypingSession
    let result: SessionResult
    let part: Part
    @State private var confetti = false

    private var celebrate: Bool { result.news.personalBest || result.ghostBeaten == true || result.news.newStars > 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(headline).font(.title2.weight(.bold))
                if let s = result.record.stars { Stars(count: s, size: 20) }
            }
            if let line = subline { Text(line).font(.callout).foregroundStyle(.secondary) }
            HStack(spacing: 8) {
                StatTile(name: "Speed", value: result.record.wpm.wpmText, unit: "wpm", colour: part.colour, filled: true, id: "resultSpeed")
                StatTile(name: "Accuracy", value: result.record.accuracy.percentText, colour: Color(hex: 0x2FA84F), id: "resultAccuracy")
                StatTile(name: "Mistakes", value: "\(result.record.mistakes)", colour: .mistake, id: "resultMistakes")
                if let p = result.record.score {
                    StatTile(name: "Points", value: "\(p)", unit: "combo \(session.sprint.bestCombo)", colour: Color(hex: 0x9B4DDB), id: "resultPoints")
                }
            }
            if let series = result.record.series, series.count >= 2 {
                Chart(Array(series.enumerated()), id: \.offset) { i, v in
                    LineMark(x: .value("Seconds", i * 5), y: .value("wpm", v)).foregroundStyle(part.colour).interpolationMethod(.catmullRom)
                    PointMark(x: .value("Seconds", i * 5), y: .value("wpm", v)).foregroundStyle(part.colour).symbolSize(28)
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { v in AxisValueLabel { if let s = v.as(Int.self) { Text("\(s) s") } } } }
                .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in AxisGridLine().foregroundStyle(.quaternary); AxisValueLabel() } }
                .frame(height: 90)
            }
            if !result.slowKeys.isEmpty {
                HStack(spacing: 6) {
                    Text("Keys to watch:").font(.callout).foregroundStyle(.secondary)
                    ForEach(result.slowKeys, id: \.key) { k in
                        HStack(spacing: 3) {
                            KeyChip(text: k.key.uppercased(), colour: Color(hex: 0x2FA84F), filled: true, size: 22)
                            Text(k.stat.recentAccuracy.percentText).font(.caption).monospacedDigit()
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                Button { session.restart(newText: false) } label: { Text("Again (Esc)") }
                    .buttonStyle(ChipButtonStyle(colour: part.colour))
                    .accessibilityIdentifier("againButton")
                Button { model.nextAfter(session) } label: { Text(nextTitle + " (Return)") }
                    .buttonStyle(MainButtonStyle(colour: part.colour))
                    .accessibilityIdentifier("nextButton")
                Spacer()
            }
        }
        .padding(16)
        .frame(maxWidth: 560)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(part.colour.opacity(0.4), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .overlay { if confetti { ConfettiView().allowsHitTesting(false) } }
        .onAppear { if celebrate && !model.pictureMode { confetti = true } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("resultCard")
    }

    private var headline: String {
        if result.ghostBeaten == true { return "You beat the ghost!" }
        if result.ghostBeaten == false { return "The ghost was faster" }
        if result.news.personalBest { return "New personal best!" }
        if let l = session.lesson {
            if result.news.unlockedLesson != nil { return "Lesson \(l.number) passed" }
            if (result.record.stars ?? 0) > 0 { return "Well done" }
            return "Almost — once more"
        }
        if case .sprint = session.kind { return "Time!" }
        return "Done"
    }

    private var subline: String? {
        if let l = session.lesson {
            if (result.record.stars ?? 0) == 0 {
                return "For a star: \(l.targetWPM) wpm with at least 95 % accuracy. Accuracy first — speed follows."
            }
            if let n = result.news.unlockedLesson, let next = Course.lesson(n) { return "Lesson \(n) is open: " + next.headline + "." }
            return "Two stars: \(l.targetWPM + 5) wpm at 97 %. Three stars: \(l.targetWPM + 10) wpm at 98 %."
        }
        if case .sprint = session.kind {
            let best = model.progress.arcadeBest["sprint"] ?? 0
            return "\(session.sprint.words) words · best combo \(session.sprint.bestCombo) · your best \(best) points"
        }
        return nil
    }

    private var nextTitle: String {
        if let l = session.lesson, model.progress.best(l.number).stars > 0, Course.lesson(l.number + 1) != nil { return "Next lesson" }
        if session.lesson != nil { return "New text" }
        switch session.kind {
        case .ghost, .daily: return "Race again"
        case .sprint: return "Sprint again"
        default: return "New text"
        }
    }
}
