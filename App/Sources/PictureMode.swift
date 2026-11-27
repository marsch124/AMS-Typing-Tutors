import AppKit
import SwiftUI
import TypingCore

/// Pictures for "How it works": every page drawn with invented values (never your own), by day and by night.
/// Run: "AMS Typing Tutors" --pictures <folder>   (writes PNGs and quits; saves nothing).
@MainActor
enum PictureMode {
    /// Invented progress: lessons 1–3 done, lesson 4 open, two weeks of practice, a few weak keys.
    static func sample(today: Date = Date()) -> TypingProgress {
        var p = TypingProgress()
        p.settings.dailyGoalMinutes = 10
        let cal = Calendar.current
        for (n, stars, wpm, acc) in [(1, 3, 24.0, 0.99), (2, 2, 19.0, 0.97), (3, 1, 14.0, 0.96)] {
            var b = LessonBest(); b.stars = stars; b.wpm = wpm; b.accuracy = acc; b.tries = 3
            p.lessons[String(n)] = b
        }
        var rng = SeededRandom(seed: 42)
        let speeds = [21.0, 22, 24, 23, 25, 26, 25, 27, 28, 27, 29, 31, 30, 33]
        for back in 0..<14 {
            guard back != 9 else { continue }
            let day = cal.date(byAdding: .day, value: -back, to: cal.startOfDay(for: today))!.addingTimeInterval(9 * 3600)
            let minutes = back == 0 ? 6.0 : Double(10 + Int(rng.next() % 6))
            let w = speeds[13 - back]
            p.runs.append(RunRecord(date: day, mode: back % 3 == 0 ? .practice : .lesson, detail: "Lesson", wpm: w,
                                    accuracy: 0.93 + Double(rng.next() % 6) / 100, seconds: minutes * 60, chars: Int(w * 5 * minutes),
                                    mistakes: 12, series: [w - 4, w - 1, w + 2, w, w + 3, w + 1]))
        }
        let keyFacts: [(String, Double, Double)] = [("a", 0.98, 0.32), ("s", 0.97, 0.36), ("d", 0.96, 0.38), ("f", 0.99, 0.30),
            ("j", 0.99, 0.29), ("k", 0.88, 0.47), ("l", 0.95, 0.40), ("ö", 0.82, 0.62), ("e", 0.90, 0.45), ("g", 0.94, 0.42), ("h", 0.93, 0.44)]
        for (k, acc, secs) in keyFacts {
            var st = KeyStat()
            for i in 0..<60 { st.add(missed: Double(i % 100) / 60 > acc, seconds: secs) }
            st.recentMissRate = 1 - acc
            p.keys[k] = st
        }
        for (pair, acc) in [("öl", 0.8), ("ke", 0.84), ("ed", 0.88), ("sk", 0.9)] {
            var st = KeyStat(); for i in 0..<20 { st.add(missed: Double(i) / 20 > acc, seconds: 0.5) }; p.pairs[pair] = st
        }
        p.arcadeBest = ["sprint": 1840, "falling": 920]
        return p
    }

    /// Every page and screen, by day and by night, as `<name>-day.png` / `<name>-night.png` at twice the size.
    static func run(model: AppModel, folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let states: [(String, () -> Void)] = [
            ("today", { model.show(.today) }),
            ("learn", { model.show(.learn) }),
            ("lesson", {
                model.show(.learn); model.start(.lesson(4))
                if let s = model.session { s.pictureTyping(String(s.text.prefix(18)), mistakeAt: 11, seconds: 11.5) }
            }),
            ("result", {
                model.show(.learn); model.start(.lesson(4))
                if let s = model.session { s.pictureTyping(s.text, mistakeAt: 30, seconds: 41) }
            }),
            ("practice", { model.show(.practice) }),
            ("arcade", { model.show(.arcade) }),
            ("ghost", {
                model.show(.arcade); model.start(.ghost(0))
                if let s = model.session { s.pictureTyping(String(s.text.prefix(40)), mistakeAt: nil, seconds: 7.4) }
            }),
            ("falling", { model.show(.arcade); model.start(.falling); model.falling?.pictureGame() }),
            ("statistics", { model.show(.statistics) }),
            ("settings", { model.show(.settings) }),
        ]
        for (name, set) in states {
            set()
            for dark in [false, true] {
                let view = RootView().environment(model)
                    .frame(width: 1120, height: 860)
                    .background(dark ? Color(white: 0.12) : Color.white)
                    .environment(\.colorScheme, dark ? .dark : .light)
                let r = ImageRenderer(content: view)
                r.scale = 2
                if let cg = r.cgImage {
                    let rep = NSBitmapImageRep(cgImage: cg)
                    try? rep.representation(using: .png, properties: [:])?
                        .write(to: folder.appendingPathComponent("\(name)-\(dark ? "night" : "day").png"))
                }
            }
        }
        model.close()
        exit(0)
    }
}
