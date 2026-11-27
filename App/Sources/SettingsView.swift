import SwiftUI
import AppKit
import TypingCore
import AMSIcons

/// Settings: every change applies and is saved at once.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showGuide = false
    @State private var showNews = false

    private let part = Part.settings
    private let blue = Color(hex: 0x2F6FEB)
    private let orange = Color(hex: 0xF2762E)
    private let green = Color(hex: 0x2FA84F)
    private let purple = Color(hex: 0x9B4DDB)
    private let pink = Color(hex: 0xD6409F)
    private let amber = Color(hex: 0xB88700)
    private let brown = Color(hex: 0x9A6230)

    var body: some View {
        @Bindable var model = model
        PageScroll {
            VStack(spacing: 8) {
                HeadCard(colour: part.colour, kicker: "Your choices", title: "Settings",
                         subtitle: "Changes apply at once.") { EmptyView() }
                    .accessibilityIdentifier("settings-head")

                Card(title: "Key sound", colour: blue) {
                    HStack(spacing: 6) {
                        ForEach(SoundPack.allCases, id: \.self) { pack in
                            Button(pack.title) { model.settings.sound = pack }
                                .buttonStyle(ChipButtonStyle(colour: blue, on: model.settings.sound == pack))
                                .accessibilityIdentifier("sound-\(pack.rawValue)")
                        }
                        Button("Try") { model.sound.preview(model.settings.sound) }
                            .buttonStyle(MainButtonStyle(colour: blue))
                            .accessibilityIdentifier("sound-try")
                    }
                    HStack(spacing: 8) {
                        Text("Volume").font(.callout)
                        ColourSlider(value: Binding(get: { model.settings.volume }, set: { model.settings.volume = $0 }), colour: blue)
                            .frame(maxWidth: 220)
                            .accessibilityIdentifier("sound-volume")
                        Text(Int((model.settings.volume * 100).rounded()).description + " %").font(.callout).monospacedDigit()
                    }
                    Toggle("Soft tone on a mistake", isOn: Binding(get: { model.settings.mistakeSound }, set: { model.settings.mistakeSound = $0 }))
                        .tint(blue).accessibilityIdentifier("sound-mistake")
                }
                .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-sound")

                HStack(alignment: .top, spacing: 8) {
                    Card(title: "Daily goal", colour: orange) {
                        HStack(spacing: 6) {
                            ForEach([5, 10, 15, 20], id: \.self) { m in
                                Button("\(m) min") { model.settings.dailyGoalMinutes = m }
                                    .buttonStyle(ChipButtonStyle(colour: orange, on: model.settings.dailyGoalMinutes == m))
                                    .accessibilityIdentifier("goal-\(m)")
                            }
                        }
                        Text("A day counts for your streak when you reach it.").font(.caption).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-goal")

                    Card(title: "Languages", colour: green) {
                        language("English", "en")
                        language("Swedish", "sv")
                    }
                    .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-languages")
                }

                Card(title: "While typing", colour: purple) {
                    Toggle("Fade the side bar and tiles while you type", isOn: Binding(get: { model.settings.fadeWhileTyping }, set: { model.settings.fadeWhileTyping = $0 }))
                        .tint(purple).accessibilityIdentifier("typing-fade")
                    Toggle("Show the hands", isOn: Binding(get: { model.settings.showHands }, set: { model.settings.showHands = $0 }))
                        .tint(purple).accessibilityIdentifier("typing-hands")
                }
                .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-typing")

                Card(title: "Keyboard", colour: pink, mark: AnyView(AppMarkView(.deckKeyboard, size: 14))) {
                    HStack(spacing: 8) {
                        Text(model.layout.name).font(.callout.weight(.semibold))
                            .accessibilityIdentifier("layout-name")
                        Button("Read again") { model.refreshLayout() }
                            .buttonStyle(ChipButtonStyle(colour: pink))
                            .accessibilityIdentifier("layout-refresh")
                    }
                    Text("The keys are drawn from the keyboard set on this Mac.").font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-keyboard-settings")

                HStack(alignment: .top, spacing: 8) {
                    Card(title: "Help", colour: amber) {
                        HStack(spacing: 6) {
                            Button("How it works") { showGuide = true }
                                .buttonStyle(ChipButtonStyle(colour: amber)).accessibilityIdentifier("help-guide")
                            Button("What's new") { showNews = true }
                                .buttonStyle(ChipButtonStyle(colour: amber)).accessibilityIdentifier("help-news")
                        }
                    }
                    .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-help")

                    Card(title: "Your data", colour: brown) {
                        Text("Saved on this Mac only, with a safety copy of each day (the last 7).").font(.caption).foregroundStyle(.secondary)
                        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([model.store.file]) }
                            .buttonStyle(ChipButtonStyle(colour: brown)).accessibilityIdentifier("data-finder")
                    }
                    .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-data")
                }

                Text("Version \(info("CFBundleShortVersionString")) (\(info("CFBundleVersion")))")
                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityIdentifier("settings-version")
            }
            .padding(12)
        }
        .toggleStyle(PillToggleStyle(colour: Color(hex: 0x2FA84F)))
        .pageBackground(part)
        .accessibilityIdentifier("settings-page")
        .sheet(isPresented: $showGuide) { GuideView() }
        .sheet(isPresented: $showNews) { WhatsNewView() }
    }

    private func language(_ name: String, _ code: String) -> some View {
        let langs = model.settings.languages
        let isOn = langs.contains(code)
        return Toggle(name, isOn: Binding(
            get: { model.settings.languages.contains(code) },
            set: { on in
                var l = model.settings.languages
                if on { if !l.contains(code) { l.append(code) } } else { l.removeAll { $0 == code } }
                if !l.isEmpty { model.settings.languages = l }
            }))
            .tint(green)
            .disabled(isOn && langs.count == 1)
            .accessibilityIdentifier("language-\(code)")
    }

    private func info(_ key: String) -> String {
        (Bundle.main.infoDictionary?[key] as? String) ?? "–"
    }
}
