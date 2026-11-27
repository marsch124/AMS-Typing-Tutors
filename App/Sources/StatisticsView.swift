import SwiftUI
import Charts
import TypingCore
import AMSIcons

/// All your typing: speed, accuracy, weak keys, personal bests, practice days and the course.
struct StatisticsView: View {
    @Environment(AppModel.self) private var model

    private let part = Part.statistics
    private let amber = Color(hex: 0xE0A800)
    private let blue = Color(hex: 0x2F6FEB)
    private let green = Color(hex: 0x2FA84F)
    private let purple = Color(hex: 0x9B4DDB)
    private let orange = Color(hex: 0xF2762E)
    private let brown = Color(hex: 0x9A6230)

    var body: some View {
        let stats = model.stats
        PageScroll {
            VStack(spacing: 8) {
                HeadCard(colour: part.colour, kicker: "All your typing", title: "Statistics",
                         subtitle: "\(Int(stats.totalMinutes.rounded())) minutes · \(stats.totalChars) characters") { EmptyView() }
                    .accessibilityIdentifier("statistics-head")
                tiles(stats)
                speedCard(stats)
                keyboardCard
                HStack(alignment: .top, spacing: 8) {
                    weakKeysCard(stats)
                    pairsCard(stats)
                }
                HStack(alignment: .top, spacing: 8) {
                    bestsCard(stats)
                    courseCard
                }
                daysCard(stats)
            }
            .padding(12)
        }
        .pageBackground(part)
        .accessibilityIdentifier("statistics-page")
    }

    // MARK: Tiles

    private func tiles(_ stats: Stats) -> some View {
        let recent = stats.recentWPM()
        let recentDays = stats.days(last: 30)
        let chars = Double(max(1, recentDays.count))
        let acc = recentDays.isEmpty ? 0 : recentDays.reduce(0) { $0 + $1.accuracy } / chars
        let best = stats.progress.bestWPM()
        return HStack(spacing: 8) {
            StatTile(name: "Speed", value: recent > 0 ? recent.wpmText : "–", unit: "wpm", colour: part.colour, filled: true, id: "stat-speed")
            StatTile(name: "Best speed", value: best > 0 ? best.wpmText : "–", unit: "wpm", colour: amber, id: "stat-best")
            StatTile(name: "Accuracy", value: acc > 0 ? acc.percentText : "–", colour: green, id: "stat-accuracy")
            StatTile(name: "Streak", value: String(stats.streak()), unit: "days · best \(stats.bestStreak())", colour: orange, id: "stat-streak")
        }
    }

    // MARK: Speed chart

    private func speedCard(_ stats: Stats) -> some View {
        let pts = stats.days(last: 30)
        return Card(title: "Speed and accuracy · last 30 days", colour: blue, mark: AnyView(AppMarkView(.graphBars, size: 14))) {
            if pts.isEmpty {
                Text("Type your first lesson — your speed shows up here.").font(.callout).foregroundStyle(.secondary)
                    .accessibilityIdentifier("speed-empty")
            } else {
                HStack(alignment: .top, spacing: 10) {
                    miniChart(pts, title: "Speed (wpm)", colour: blue) { $0.wpm }
                    miniChart(pts, title: "Accuracy (%)", colour: green) { $0.accuracy * 100 }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-speed")
    }

    private func miniChart(_ pts: [Stats.DayPoint], title: String, colour: Color, value: @escaping (Stats.DayPoint) -> Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(colour)
            Chart(pts) { p in
                LineMark(x: .value("Day", p.day, unit: .day), y: .value(title, value(p)))
                    .foregroundStyle(colour).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                PointMark(x: .value("Day", p.day, unit: .day), y: .value(title, value(p)))
                    .foregroundStyle(colour).symbolSize(46)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.caption2) } }
            .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Color.secondary.opacity(0.15)); AxisValueLabel().font(.caption2) } }
            .frame(height: 110)
        }
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("chart-\(title)")
    }

    // MARK: Keyboard

    private var keyboardCard: some View {
        Card(title: "Your keyboard", colour: purple, mark: AnyView(AppMarkView(.deckKeyboard, size: 14))) {
            KeyboardView(layout: model.layout, style: .heat(model.progress.keys))
                .frame(width: 600, height: 600 * 5.45 / KeyboardView.units)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .contain)
        .accessibilityIdentifier("heat-keyboard")
            Text("The redder a key, the more often it was missed.").font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-keyboard")
    }

    // MARK: Weak keys and pairs

    private func weakKeysCard(_ stats: Stats) -> some View {
        let weak = stats.weakestKeys(5)
        return Card(title: "Weakest keys", colour: orange) {
            if weak.isEmpty {
                Text("Nothing yet — keep typing.").font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(weak, id: \.key) { item in
                    HStack(spacing: 8) {
                        KeyChip(text: item.key.uppercased(), colour: orange, filled: true)
                        Text(item.stat.accuracy.percentText).font(.callout.weight(.semibold)).monospacedDigit()
                        if item.stat.wpm > 0 {
                            Text("\(item.stat.wpm.wpmText) wpm").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("weak-key-\(item.key)")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-weak-keys")
    }

    private func pairsCard(_ stats: Stats) -> some View {
        let pairs = stats.weakestPairs(5)
        return Card(title: "Tricky letter pairs", colour: brown) {
            if pairs.isEmpty {
                Text("Nothing yet — keep typing.").font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(pairs, id: \.pair) { item in
                    HStack(spacing: 8) {
                        Text(item.pair).font(.system(.callout, design: .rounded).weight(.bold)).foregroundStyle(brown)
                        Text(item.stat.accuracy.percentText).font(.callout.weight(.semibold)).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("weak-pair-\(item.pair)")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-pairs")
    }

    // MARK: Bests and course

    private func bestsCard(_ stats: Stats) -> some View {
        let bests = stats.bests()
        return Card(title: "Personal bests", colour: amber, mark: AnyView(AppMarkView(.star, size: 14))) {
            if bests.isEmpty {
                Text("Your best speeds show up here.").font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(bests, id: \.mode) { b in
                    HStack(spacing: 8) {
                        Text(b.mode.title).font(.callout).foregroundStyle(.secondary)
                        Text("\(b.wpm.wpmText) wpm").font(.callout.weight(.bold)).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("best-\(b.mode.rawValue)")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-bests")
    }

    private var courseCard: some View {
        let stars = model.progress.totalStars
        let passed = Course.lessons.filter { model.progress.best($0.number).stars > 0 }.count
        let total = Course.lessons.count
        return Card(title: "Course", colour: green, mark: AnyView(AppMarkView(.typingCourse, size: 14))) {
            BarRow(name: "Stars", value: Double(stars), maxValue: Double(total * 3), label: "\(stars) of \(total * 3)", colour: green, strong: true, nameWidth: 56)
            BarRow(name: "Lessons", value: Double(passed), maxValue: Double(total), label: "\(passed) of \(total)", colour: green, nameWidth: 56)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-course")
    }

    // MARK: Practice days

    private func daysCard(_ stats: Stats) -> some View {
        let cal = stats.calendar
        let goal = Double(max(1, model.progress.settings.dailyGoalMinutes))
        let byDay = stats.minutesByDay()
        let today = cal.startOfDay(for: Date())
        let weekStart = cal.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let first = cal.date(byAdding: .day, value: -7 * 11, to: weekStart) ?? today
        return Card(title: "Practice days", colour: part.colour, mark: AnyView(AppMarkView(.typingFlame, size: 14))) {
            HStack(alignment: .top, spacing: 3) {
                ForEach(0..<12, id: \.self) { w in
                    VStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { d in
                            let day = cal.date(byAdding: .day, value: w * 7 + d, to: first) ?? first
                            let m = byDay[day] ?? 0
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(day > today ? Color.clear : (m >= goal ? part.colour : (m > 0 ? part.colour.opacity(0.35) : Color.secondary.opacity(0.12))))
                                .frame(width: 14, height: 14)
                        }
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Practice days, last 12 weeks")
            .accessibilityIdentifier("practice-calendar")
            HStack(spacing: 10) {
                Text("Streak \(stats.streak()) · best \(stats.bestStreak())").font(.callout.weight(.semibold)).monospacedDigit()
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2).fill(part.colour).frame(width: 9, height: 9)
                    Text("goal reached").font(.caption).foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 2).fill(part.colour.opacity(0.35)).frame(width: 9, height: 9)
                    Text("some practice").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-days")
    }
}
