import SwiftUI
import TypingCore
import AMSIcons

// MARK: Today

/// The first page: today's goal ring, the streak, the next lesson, the daily challenge, the week's speed,
/// your weakest keys and a quote.
struct TodayView: View {
    @Environment(AppModel.self) private var model
    private let part = Part.today

    var body: some View {
        let stats = model.stats
        let goal = Double(model.settings.dailyGoalMinutes)
        let done = stats.minutes(on: Date())
        PageScroll {
            VStack(alignment: .leading, spacing: 10) {
                head(done: done, goal: goal, streak: stats.streak(), best: stats.bestStreak())
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    learnCard
                    dailyCard
                    weekCard(stats)
                    weakCard(stats)
                }
                quote
            }
            .padding(14)
        }
        .pageBackground(part)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("todayPage")
    }

    private func head(done: Double, goal: Double, streak: Int, best: Int) -> some View {
        let left = max(0, goal - done)
        return HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.3), lineWidth: 10)
                Circle().trim(from: 0, to: min(1, done / goal))
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(Int(done.rounded(.down)))").font(.title2.weight(.bold)).monospacedDigit()
                    Text("of \(Int(goal)) min").font(.caption2)
                }
            }
            .frame(width: 78, height: 78)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("goalRing")
            VStack(alignment: .leading, spacing: 3) {
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased()).font(.caption.weight(.bold)).tracking(0.6).opacity(0.85)
                Text(left > 0 ? "\(Int(left.rounded(.up))) minutes to today's goal" : "Today's goal reached")
                    .font(.title2.weight(.bold))
                HStack(spacing: 5) {
                    AppMarkView(.typingFlame, size: 17)
                    Text("\(streak) day\(streak == 1 ? "" : "s")").font(.callout.weight(.bold))
                    Text("in a row · best \(best)").font(.callout)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("streak")
            }
            Spacer()
            Button { model.part = .learn; model.start(.lesson(model.progress.currentLesson)) } label: {
                Text("Continue lesson \(model.progress.currentLesson)")
            }
            .buttonStyle(ChipButtonStyle(colour: part.colour, on: false))
            .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
            .accessibilityIdentifier("continueLesson")
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(part.colour, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var learnCard: some View {
        let n = model.progress.currentLesson
        let l = Course.lesson(n)!
        let known = Course.known(upTo: n).filter { $0 != " " && $0.first?.isLetter == true }
        let next = Course.lesson(n + 1)
        return Card(title: "Learn · lesson \(n) of \(Course.lessons.count)", colour: Part.learn.colour, mark: AnyView(AppMarkView(.typingCourse, size: 14))) {
            Text(l.headline).font(.headline)
            HStack(spacing: 3) {
                ForEach(known.sorted().suffix(11), id: \.self) { k in
                    KeyChip(text: k.uppercased(), colour: Part.learn.colour, filled: l.newKeys.contains(k), size: 21)
                }
                if let nx = next?.newKeys.first(where: { $0.first?.isLetter == true }) {
                    KeyChip(text: nx.uppercased(), colour: .secondary, size: 21, dashed: true)
                }
            }
            Text("\(model.progress.totalStars) of \(Course.lessons.count * 3) stars").font(.caption).foregroundStyle(.secondary)
        }
        .onTapGesture { model.part = .learn }
        .accessibilityIdentifier("todayLearn")
    }

    private var dailyCard: some View {
        let p = TextLibrary.shared.dailyPassage(on: Date(), languages: model.progress.settings.languages)
        let today = model.progress.runs.filter { $0.mode == .daily && Calendar.current.isDateInToday($0.date) }
        return Card(title: "Arcade · daily challenge", colour: Part.arcade.colour, mark: AnyView(AppMarkView(.calendar, size: 14))) {
            Text("\"" + String(p.text.prefix(70)) + (p.text.count > 70 ? "…\"" : "\"")).font(.callout.weight(.semibold)).lineLimit(2)
            Text(today.isEmpty ? "Not tried yet today" : "Best today: \(today.map(\.wpm).max()!.wpmText) wpm — beat it later")
                .font(.caption).foregroundStyle(.secondary)
            Button { model.part = .arcade; model.start(.daily) } label: { Text("Play") }
                .buttonStyle(ChipButtonStyle(colour: Part.arcade.colour))
                .accessibilityIdentifier("todayDaily")
        }
    }

    private func weekCard(_ stats: Stats) -> some View {
        let days = stats.days(last: 7)
        let maxW = max(30, days.map(\.wpm).max() ?? 30)
        return Card(title: "Speed · last 7 days", colour: Part.statistics.colour, mark: AnyView(AppMarkView(.graphBars, size: 14))) {
            if days.isEmpty {
                Text("Your speed shows up here after your first lesson.").font(.callout).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 2) {
                    ForEach(days) { d in
                        BarRow(name: d.day.formatted(.dateTime.weekday(.abbreviated)), value: d.wpm, maxValue: maxW,
                               label: d.wpm.wpmText, colour: Part.statistics.colour, strong: Calendar.current.isDateInToday(d.day))
                    }
                }
            }
        }
        .accessibilityIdentifier("todayWeek")
    }

    private func weakCard(_ stats: Stats) -> some View {
        let weak = stats.weakestKeys(3)
        return Card(title: "Practice · your weakest keys", colour: Part.practice.colour, mark: AnyView(AppMarkView(.goal, size: 14))) {
            if weak.isEmpty {
                Text("After a few lessons, the keys you miss most show up here.").font(.callout).foregroundStyle(.secondary)
            } else {
                HStack(spacing: 10) {
                    ForEach(weak, id: \.key) { k in
                        VStack(spacing: 2) {
                            KeyChip(text: k.key.uppercased(), colour: Part.practice.colour, filled: true, size: 32)
                            Text(k.stat.recentAccuracy.percentText).font(.caption).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                }
                Button { model.part = .practice; model.start(.practice(.weakKeys)) } label: { Text("Drill these keys") }
                    .buttonStyle(MainButtonStyle(colour: Part.practice.colour))
                    .accessibilityIdentifier("drillWeakKeys")
            }
        }
    }

    private var quote: some View {
        let qs = TextLibrary.shared.quotes(model.progress.settings.languages)
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return Group {
            if !qs.isEmpty {
                let q = qs[(day * 31) % qs.count]
                HStack(spacing: 8) {
                    AppMarkView(.textMessage, size: 16).foregroundStyle(Part.today.colour)
                    Text("\"\(q.text)\" — \(q.author)").font(.callout.italic()).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("todayQuote")
            }
        }
    }
}

// MARK: Learn — the course

struct LearnView: View {
    @Environment(AppModel.self) private var model
    private let part = Part.learn

    var body: some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 10) {
                HeadCard(colour: part.colour, kicker: "Learn · touch typing, from the home row",
                         title: "Lesson \(model.progress.currentLesson) of \(Course.lessons.count)",
                         subtitle: "A star needs the target speed at 95 % accuracy — then the next lesson opens.") {
                    Button { model.start(.lesson(model.progress.currentLesson)) } label: { Text("Continue") }
                        .buttonStyle(ChipButtonStyle(colour: part.colour))
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                        .accessibilityIdentifier("continueCourse")
                }
                ForEach(Array(Stage.allCases.enumerated()), id: \.element) { i, stage in
                    let colour = stageColours[i]
                    VStack(alignment: .leading, spacing: 6) {
                        Text(stage.title.uppercased()).font(.caption.weight(.bold)).tracking(0.6).foregroundStyle(colour)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                            ForEach(Course.lessons.filter { $0.stage == stage }) { l in lessonTile(l, colour: colour) }
                        }
                    }
                }
            }
            .padding(14)
        }
        .pageBackground(part)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("learnPage")
    }

    private let stageColours = [Color(hex: 0x2F6FEB), Color(hex: 0x6E56CF), Color(hex: 0x9B4DDB), Color(hex: 0xD6409F)]

    private func lessonTile(_ l: Lesson, colour: Color) -> some View {
        let best = model.progress.best(l.number)
        let open = model.progress.isOpen(l.number)
        let current = l.number == model.progress.currentLesson
        return Button { if open { model.start(.lesson(l.number)) } } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text("\(l.number)").font(.caption.weight(.bold)).monospacedDigit()
                        .frame(width: 20, height: 20)
                        .background(current ? Color.white : colour.opacity(open ? 0.2 : 0.08), in: Circle())
                        .foregroundStyle(current ? colour : (open ? colour : .secondary))
                    if !open { AppMarkView(.lock, size: 12).foregroundStyle(.secondary) }
                    Spacer(minLength: 2)
                    Stars(count: best.stars, size: 11).opacity(open ? 1 : 0.4)
                }
                Text(l.newKeys.isEmpty || l.kind != .newKeys ? l.title : l.newKeys.map { $0.uppercased() }.joined(separator: " "))
                    .font(.callout.weight(.bold)).lineLimit(1)
                Text(best.tries > 0 ? "Best \(best.wpm.wpmText) wpm · \(best.accuracy.percentText)" : "Goal \(l.targetWPM) wpm")
                    .font(.caption2).foregroundStyle(current ? Color.white.opacity(0.9) : .secondary)
            }
            .foregroundStyle(current ? Color.white : (open ? Color.primary : Color.secondary))
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(current ? colour : colour.opacity(open ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!open)
        .accessibilityIdentifier("lesson-\(l.number)")
    }
}

// MARK: Practice

struct PracticeView: View {
    @Environment(AppModel.self) private var model
    private let part = Part.practice
    private let colours: [PracticeSource: Color] = [.words: Color(hex: 0x2FA84F), .quotes: Color(hex: 0xF2762E),
                                                     .openings: Color(hex: 0x2F6FEB), .weakKeys: Color(hex: 0xD6409F)]

    var body: some View {
        @Bindable var model = model
        PageScroll {
            VStack(alignment: .leading, spacing: 10) {
                HeadCard(colour: part.colour, kicker: "Practice", title: "Free typing against the clock",
                         subtitle: "Every letter counts towards your statistics and today's goal.") {
                    HStack(spacing: 4) {
                        ForEach([30, 60, 120], id: \.self) { s in
                            Button { model.settings.practiceSeconds = s } label: { Text(s < 60 ? "\(s) s" : "\(s / 60) min") }
                                .buttonStyle(ChipButtonStyle(colour: .white, on: false))
                                .background(model.settings.practiceSeconds == s ? Color.white.opacity(0.35) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                                .accessibilityIdentifier("practice-\(s)")
                        }
                    }
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(PracticeSource.allCases) { s in source(s) }
                }
                HStack(spacing: 8) {
                    Text("Languages:").font(.callout).foregroundStyle(.secondary)
                    Text(model.settings.languages.map { $0 == "sv" ? "Swedish" : "English" }.joined(separator: " and "))
                        .font(.callout.weight(.semibold))
                    Text("· change in Settings").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
        }
        .pageBackground(part)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("practicePage")
    }

    private func source(_ s: PracticeSource) -> some View {
        let colour = colours[s] ?? part.colour
        let best = model.progress.runs.filter { $0.mode == .practice && $0.detail == s.title }.map(\.wpm).max()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                mark(s).foregroundStyle(.white).frame(width: 34, height: 34)
                    .background(colour, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text(s.title).font(.headline).foregroundStyle(colour)
            }
            Text(s.line).font(.callout).foregroundStyle(.secondary)
            Text(best.map { "Your best: \($0.wpmText) wpm" } ?? "Not typed yet").font(.caption.weight(.semibold)).foregroundStyle(colour)
            Button { model.start(.practice(s)) } label: { Text("Start") }
                .buttonStyle(MainButtonStyle(colour: colour))
                .accessibilityIdentifier("practice-\(s.rawValue)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(colour.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder private func mark(_ s: PracticeSource) -> some View {
        switch s {
        case .words: AppMarkView(.seedWords, size: 20)
        case .quotes: AppMarkView(.textMessage, size: 20)
        case .openings: IconMark(.hand("book"), size: 20)
        case .weakKeys: AppMarkView(.goal, size: 20)
        }
    }
}
