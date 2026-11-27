import SwiftUI
import TypingCore
import AMSIcons

@main
struct TypingTutorsApp: App {
    @State private var model: AppModel

    init() {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--pictures"), i + 1 < args.count {
            // Picture mode: draws the guide's pictures with invented values into a folder, then quits.
            let m = AppModel(pictureMode: true, sample: PictureMode.sample())
            _model = State(initialValue: m)
            PictureMode.run(model: m, folder: URL(fileURLWithPath: args[i + 1]))
        } else {
            let test = args.contains("-uitest")
            let m = AppModel(testMode: test, sample: test ? PictureMode.sample() : nil)
            if let i = args.firstIndex(of: "-part"), i + 1 < args.count, let p = Part(rawValue: args[i + 1]) { m.part = p }
            _model = State(initialValue: m)
        }
    }

    var body: some Scene {
        WindowGroup("AMS Typing Tutors") {
            RootView()
                .environment(model)
                .frame(minWidth: 980, minHeight: 720)
        }
        .defaultSize(width: 1120, height: 860)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Go") {
                ForEach(Part.allCases) { p in
                    Button(p.title) { model.show(p) }.keyboardShortcut(p.shortcut, modifiers: .command)
                }
            }
        }
    }
}

/// The window: a side bar with the six parts, and the open page or typing screen on the right.
struct RootView: View {
    @Environment(AppModel.self) private var model

    private var faded: Bool { (model.session?.isTyping ?? false) && model.settings.fadeWhileTyping }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .opacity(faded ? 0.35 : 1)
                .animation(.easeInOut(duration: 0.35), value: faded)
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(.background)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Part.allCases.filter { $0 != .settings }) { p in item(p) }
            Spacer()
            item(.settings)
            Text("Version " + version).font(.caption2).foregroundStyle(.tertiary).padding(.horizontal, 10).padding(.bottom, 8)
                .accessibilityIdentifier("version")
        }
        .padding(.top, 10).padding(.horizontal, 8)
        .frame(width: 176)
        .background(Color.primary.opacity(0.035))
    }

    private func item(_ p: Part) -> some View {
        let on = model.part == p
        return Button { model.show(p) } label: {
            HStack(spacing: 8) {
                p.mark(size: 16).foregroundStyle(p.colour)
                Text(p.title).font(.body.weight(on ? .semibold : .regular))
                Spacer()
                if p == .today { streakBadge }
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(on ? p.colour.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("side-\(p.rawValue)")
    }

    @ViewBuilder private var streakBadge: some View {
        let s = model.stats.streak()
        if s > 0 {
            HStack(spacing: 2) {
                AppMarkView(.typingFlame, size: 12)
                Text("\(s)").font(.caption.weight(.bold)).monospacedDigit()
            }
            .foregroundStyle(Part.today.colour)
            .accessibilityLabel("\(s) days in a row")
        }
    }

    @ViewBuilder private var detail: some View {
        if let s = model.session {
            TypingScreen(session: s).id(ObjectIdentifier(s))
        } else if let f = model.falling {
            FallingWordsView(session: f)
        } else {
            switch model.part {
            case .today: TodayView()
            case .learn: LearnView()
            case .practice: PracticeView()
            case .arcade: ArcadeView()
            case .statistics: StatisticsView()
            case .settings: SettingsView()
            }
        }
    }

    private var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "?") (\(i?["CFBundleVersion"] as? String ?? "?"))"
    }
}
