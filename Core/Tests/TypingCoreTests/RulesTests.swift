import XCTest
@testable import TypingCore

/// One small test per rule (his "lean tests" rule): each runs in well under a second.
final class RulesTests: XCTestCase {
    let sv = KeyboardLayout.swedish

    func testSwedishKeysAndFingers() {
        XCTAssertEqual(sv.stroke(for: "ö")?.key.finger, .rightPinky)
        XCTAssertEqual(sv.stroke(for: "f")?.key.isHomeBump, true)
        let capitalA = sv.stroke(for: "A")!
        XCTAssertTrue(capitalA.shift)
        XCTAssertEqual(capitalA.shiftFinger, .rightPinky, "Shift is pressed with the other hand")
        XCTAssertEqual(sv.stroke(for: "?")?.key.base, "+")
        XCTAssertNil(sv.stroke(for: "@"))
    }

    func testCourseOpensLettersInOrder() {
        XCTAssertEqual(Course.lessons.count, 30)
        XCTAssertEqual(Course.letters(upTo: 1), ["f", "j"])
        XCTAssertTrue(Course.letters(upTo: 4).isSuperset(of: ["a", "s", "d", "f", "j", "k", "l", "ö"]))
        XCTAssertFalse(Course.letters(upTo: 7).contains("e"))
        XCTAssertEqual(Course.letters(upTo: 21).count, 29, "a–z plus å ä ö after the bottom row")
    }

    func testStarsNeedAccuracyFirst() {
        XCTAssertEqual(Course.stars(wpm: 40, accuracy: 0.94, target: 12), 0, "fast but sloppy earns nothing")
        XCTAssertEqual(Course.stars(wpm: 12, accuracy: 0.95, target: 12), 1)
        XCTAssertEqual(Course.stars(wpm: 17, accuracy: 0.97, target: 12), 2)
        XCTAssertEqual(Course.stars(wpm: 22, accuracy: 0.98, target: 12), 3)
    }

    func testRunWaitsForTheRightKeyAndScores() {
        var r = TypingRun(text: "fjfj")
        XCTAssertEqual(r.type("f", at: 0), .correct)
        XCTAssertEqual(r.type("k", at: 0.5), .wrong(expected: "j"))
        XCTAssertEqual(r.position, 1, "a wrong key never moves the cursor")
        XCTAssertEqual(r.type("j", at: 1), .correct)
        _ = r.type("f", at: 2)
        XCTAssertEqual(r.type("j", at: 3), .finished)
        XCTAssertEqual(r.accuracy, 0.8, accuracy: 0.001)     // 4 right of 5 presses
        XCTAssertEqual(r.wpm(), 12, accuracy: 0.001)         // 3 characters in 3 s = 60/min = 12 wpm
        XCTAssertEqual(r.missed, [1])
    }

    func testAddingALessonGivesStarsOpensTheNextAndLearnsKeys() {
        var p = TypingProgress()
        XCTAssertFalse(p.isOpen(2))
        var r = TypingRun(text: "ff jj")
        for (i, c) in "ff jj".enumerated() { _ = r.type(c, at: Double(i) * 0.3) }
        let rec = RunRecord(date: Date(), mode: .lesson, detail: "Lesson 1", lesson: 1, wpm: r.wpm(), accuracy: r.accuracy,
                            seconds: 1.2, chars: 5, mistakes: 0, stars: 2)
        let news = p.add(run: r, record: rec)
        XCTAssertEqual(news.newStars, 2)
        XCTAssertEqual(news.unlockedLesson, 2)
        XCTAssertTrue(p.isOpen(2))
        XCTAssertEqual(p.currentLesson, 2)
        XCTAssertEqual(p.keys["f"]?.hits, 2)
        XCTAssertEqual(p.pairs["jj"]?.hits, 1)
        XCTAssertNil(p.keys[" "], "the space is not a key to learn")
    }

    func testPersonalBestOnlyBeatsAnEarlierBest() {
        var p = TypingProgress()
        let run = TypingRun(text: "")
        func rec(_ w: Double) -> RunRecord { RunRecord(date: Date(), mode: .practice, detail: "Words", wpm: w, accuracy: 1, seconds: 60, chars: 100, mistakes: 0) }
        XCTAssertFalse(p.add(run: run, record: rec(30)).personalBest, "the very first run is not a record")
        XCTAssertFalse(p.add(run: run, record: rec(25)).personalBest)
        XCTAssertTrue(p.add(run: run, record: rec(31)).personalBest)
    }

    func testStreakCountsDaysWithTheGoalAndSurvivesTheMorning() {
        var p = TypingProgress()
        p.settings.dailyGoalMinutes = 10
        let cal = Calendar(identifier: .gregorian)
        let today = cal.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 9))!
        for back in 1...3 {
            let d = cal.date(byAdding: .day, value: -back, to: today)!
            p.runs.append(RunRecord(date: d, mode: .lesson, detail: "", wpm: 20, accuracy: 1, seconds: 600, chars: 1000, mistakes: 0))
        }
        let s = Stats(p, calendar: cal)
        XCTAssertEqual(s.streak(today: today), 3, "today not reached yet: the streak still stands")
        p.runs.append(RunRecord(date: today, mode: .lesson, detail: "", wpm: 20, accuracy: 1, seconds: 660, chars: 1000, mistakes: 0))
        XCTAssertEqual(Stats(p, calendar: cal).streak(today: today), 4)
        XCTAssertEqual(Stats(p, calendar: cal).bestStreak(), 4)
    }

    func testWeakestKeysAreTheMissedOnes() {
        var p = TypingProgress()
        for _ in 0..<10 { p.keys["a", default: KeyStat()].add(missed: false, seconds: 0.3) }
        for i in 0..<10 { p.keys["ö", default: KeyStat()].add(missed: i % 2 == 0, seconds: 0.6) }
        XCTAssertEqual(Stats(p).weakestKeys(1).first?.key, "ö")
    }

    func testLessonTextUsesOnlyKnownLettersAndBringsTheNewOnes() {
        var rng = SeededRandom(seed: 7)
        let maker = TextMaker(languages: ["en", "sv"], layout: sv)
        for n in [1, 4, 8, 12, 16, 18] {
            let l = Course.lesson(n)!
            let text = maker.lesson(l, rng: &rng)
            let known = Course.known(upTo: n)
            XCTAssertFalse(text.isEmpty)
            XCTAssertTrue(text.allSatisfy { known.contains(String($0)) }, "lesson \(n): \(text)")
            for k in l.newKeys { XCTAssertTrue(text.contains(k), "lesson \(n) brings \(k)") }
        }
    }

    func testCleanerMakesTextTypeable() {
        XCTAssertEqual(TextCleaner.typeable("“Café” – naïve…", layout: sv), "\"Cafe\" - naive...")
        XCTAssertEqual(TextCleaner.typeable("Mörk  \n natt", layout: sv), "Mörk natt")
    }

    func testDailyChallengeIsTheSameAllDayAndChangesNextDay() {
        let lib = TextLibrary(words: [:], quotes: (0..<20).map { Passage(text: "Quote number \($0)", author: "A", lang: "en") }, openings: [])
        let cal = Calendar(identifier: .gregorian)
        let morning = cal.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 7))!
        let evening = cal.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 22))!
        let tomorrow = cal.date(byAdding: .day, value: 1, to: morning)!
        XCTAssertEqual(lib.dailyPassage(on: morning, languages: ["en"], calendar: cal), lib.dailyPassage(on: evening, languages: ["en"], calendar: cal))
        XCTAssertNotEqual(lib.dailyPassage(on: morning, languages: ["en"], calendar: cal), lib.dailyPassage(on: tomorrow, languages: ["en"], calendar: cal))
    }

    func testSprintComboMultipliesAndAMistakeEndsIt() {
        var s = SprintScore()
        s.wordDone("hej")                       // combo 1 → ×1.1 → 33
        XCTAssertEqual(s.points, 33)
        s.mistake(); s.wordDone("hej")          // combo 0 → ×1.0 → +30
        XCTAssertEqual(s.points, 63)
        XCTAssertEqual(s.combo, 0)
        XCTAssertEqual(s.bestCombo, 1)
    }

    func testFallingWordsCostALifeOnTheFloorAndScoreWhenTyped() {
        var g = FallingGame(words: ["hej"], seed: 3)
        g.tick(0.5)
        XCTAssertEqual(g.words.count, 1)
        XCTAssertEqual(g.type("h"), .correct)
        XCTAssertEqual(g.type("x"), .wrong(expected: "e"))
        _ = g.type("e")
        XCTAssertEqual(g.type("j"), .finished)
        XCTAssertEqual(g.score, 30)
        g.tick(20); g.tick(20)   // a new word appears, then falls all the way
        XCTAssertEqual(g.lives, 2, "a word that reaches the floor costs one life")
    }

    func testGhostReplaysTheBestRunOrAnEvenPace() {
        XCTAssertEqual(Ghost.position(times: [0, 0.5, 1, 1.5], seconds: 1.0, length: 4), 3)
        XCTAssertEqual(Ghost.position(times: nil, seconds: 12, length: 500, pace: 25), 25)   // 25 wpm = 125 chars/min
    }

    func testStoreKeepsASafetyCopyAndFallsBackWhenTheFileIsBroken() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = ProgressStore(folder: dir)
        var p = TypingProgress(); p.settings.dailyGoalMinutes = 15
        let cal = Calendar(identifier: .gregorian)
        try store.save(p, now: cal.date(from: DateComponents(year: 2026, month: 11, day: 26))!)
        p.settings.dailyGoalMinutes = 20
        try store.save(p, now: cal.date(from: DateComponents(year: 2026, month: 11, day: 27))!)
        XCTAssertEqual(store.safetyCopies().count, 1)
        try Data("not json".utf8).write(to: store.file)
        XCTAssertEqual(store.load().settings.dailyGoalMinutes, 15, "the newest good safety copy is used")
    }

    func testOldOrPartialFilesStillOpen() throws {
        let json = #"{"settings":{"dailyGoalMinutes":5},"runs":[{"wpm":21,"mode":"practice"}],"futureField":1}"#
        let p = try JSONDecoder().decode(TypingProgress.self, from: Data(json.utf8))
        XCTAssertEqual(p.settings.dailyGoalMinutes, 5)
        XCTAssertEqual(p.settings.sound, .soft)
        XCTAssertEqual(p.runs.first?.wpm, 21)
    }
}
