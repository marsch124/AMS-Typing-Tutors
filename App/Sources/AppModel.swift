import SwiftUI
import TypingCore

/// What is open on the right side: a page of the side bar, or a typing screen started from one.
enum Screen: Equatable {
    case lesson(Int)
    case practice(PracticeSource)
    case ghost(Int)          // track number
    case falling
    case daily
    case sprint
}

/// The texts Practice offers.
enum PracticeSource: String, CaseIterable, Identifiable, Equatable {
    case words, quotes, openings, weakKeys
    var id: String { rawValue }
    var title: String {
        switch self {
        case .words: return "Common words"
        case .quotes: return "Inspiring quotes"
        case .openings: return "Book openings"
        case .weakKeys: return "Your weakest keys"
        }
    }
    var line: String {
        switch self {
        case .words: return "The most used words, in random order."
        case .quotes: return "Short quotes, with who said them."
        case .openings: return "First lines of classic books."
        case .weakKeys: return "Words full of the keys you miss most."
        }
    }
}

/// The whole app's state: your progress (saved on this Mac), the keyboard, the sound and what is open.
@MainActor @Observable
final class AppModel {
    var progress: TypingProgress
    var part: Part = .today
    var screen: Screen?
    var layout: KeyboardLayout
    /// A typing screen that takes the keys right now.
    var session: TypingSession?
    /// The Falling words game, while it is open.
    var falling: FallingSession?
    private var keys: KeyInput?
    /// True while pictures for the guide are made with invented values: nothing is saved.
    let pictureMode: Bool
    /// Screen tests: invented values, keys on, nothing saved, the same texts every time.
    let testMode: Bool
    let store: ProgressStore
    let sound = SoundPlayer()
    var lastSaveError: String?

    init(pictureMode: Bool = false, testMode: Bool = false, sample: TypingProgress? = nil) {
        self.pictureMode = pictureMode
        self.testMode = testMode
        store = ProgressStore.standard()
        progress = sample ?? (pictureMode ? TypingProgress() : store.load())
        layout = pictureMode || testMode ? .swedish : LayoutReader.current()
        sound.apply(progress.settings)
        sound.muted = pictureMode || testMode
        if !pictureMode { keys = KeyInput(model: self) }
    }

    var settings: TypingSettings {
        get { progress.settings }
        set { progress.settings = newValue; sound.apply(newValue); save() }
    }

    var stats: Stats { Stats(progress) }

    var maker: TextMaker { TextMaker(languages: progress.settings.languages, layout: layout) }

    func save() {
        guard !pictureMode, !testMode else { return }
        do { try store.save(progress); lastSaveError = nil } catch { lastSaveError = error.localizedDescription }
    }

    /// Adds a finished run to the history and saves.
    func record(_ run: TypingRun, _ record: RunRecord) -> RunNews {
        let news = progress.add(run: run, record: record)
        save()
        return news
    }

    func close() {
        session?.stop()
        session = nil
        falling?.stop()
        falling = nil
        screen = nil
    }

    func show(_ p: Part) {
        close()
        part = p
    }

    /// Reads the Mac's keyboard again (after a change in System Settings).
    func refreshLayout() { if !pictureMode { layout = LayoutReader.current() } }

    var weakKeys: [String] { stats.weakestKeys(3).map(\.key) }
}
