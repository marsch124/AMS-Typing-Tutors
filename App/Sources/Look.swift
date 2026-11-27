import SwiftUI
import TypingCore
import AMSIcons

// MARK: Colours

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    /// A mistake. Red means only this in the whole app.
    static let mistake = Color(hex: 0xE5484D)
}

/// The parts of the app, each with its own colour for its headings, cards and main buttons.
enum Part: String, CaseIterable, Identifiable, Hashable {
    case today, learn, practice, arcade, statistics, settings
    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Today"
        case .learn: return "Learn"
        case .practice: return "Practice"
        case .arcade: return "Arcade"
        case .statistics: return "Statistics"
        case .settings: return "Settings"
        }
    }

    var colour: Color {
        switch self {
        case .today: return Color(hex: 0xF2762E)
        case .learn: return Color(hex: 0x2F6FEB)
        case .practice: return Color(hex: 0x2FA84F)
        case .arcade: return Color(hex: 0x9B4DDB)
        case .statistics: return Color(hex: 0xD6409F)
        case .settings: return Color(hex: 0x6B7280)
        }
    }

    @ViewBuilder func mark(size: CGFloat = 16) -> some View {
        switch self {
        case .today: AppMarkView(.today, size: size)
        case .learn: AppMarkView(.typingCourse, size: size)
        case .practice: AppMarkView(.deckKeyboard, size: size)
        case .arcade: AppMarkView(.typingArcade, size: size)
        case .statistics: AppMarkView(.graphBars, size: size)
        case .settings: ControlMarkView(.settings, size: size)
        }
    }

    /// ⌘1 … ⌘6
    var shortcut: KeyEquivalent { KeyEquivalent(Character(String((Part.allCases.firstIndex(of: self) ?? 0) + 1))) }
}

extension Finger {
    /// The colour of a finger: on its keys, on the drawn hands and on the cursor when it is that finger's turn.
    var colour: Color {
        switch self {
        case .leftPinky: return Color(hex: 0xD6409F)
        case .leftRing: return Color(hex: 0xF08A24)
        case .leftMiddle: return Color(hex: 0xE0A800)
        case .leftIndex: return Color(hex: 0x3FA34D)
        case .thumb: return Color(hex: 0x8E8E93)
        case .rightIndex: return Color(hex: 0x2F6FEB)
        case .rightMiddle: return Color(hex: 0x6E56CF)
        case .rightRing: return Color(hex: 0xA855F7)
        case .rightPinky: return Color(hex: 0x9A6230)
        }
    }
}

// MARK: Building blocks

/// The head card of a page: filled with the part's colour, white words.
struct HeadCard<Trailing: View>: View {
    var colour: Color
    var kicker: String
    var title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker.uppercased()).font(.caption.weight(.bold)).tracking(0.6).opacity(0.85)
                Text(title).font(.title2.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                if let subtitle { Text(subtitle).font(.callout).opacity(0.9) }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(colour, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// A small number tile: name in small capitals, the figure under it. `filled` = the part's full colour.
struct StatTile: View {
    var name: String
    var value: String
    var unit: String? = nil
    var colour: Color
    var filled = false
    var id: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name.uppercased()).font(.caption2.weight(.bold)).tracking(0.5).opacity(0.85)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(.title3.weight(.bold)).monospacedDigit()
                if let unit { Text(unit).font(.caption.weight(.semibold)) }
            }
        }
        .foregroundStyle(filled ? Color.white : colour)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(filled ? colour : colour.opacity(0.13), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id ?? "tile-\(name)")
    }
}

/// A card with a coloured name at the top and a pale ground of its colour.
struct Card<Content: View>: View {
    var title: String
    var colour: Color
    var mark: AnyView? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if let mark { mark.foregroundStyle(colour) }
                Text(title.uppercased()).font(.caption.weight(.bold)).tracking(0.6).foregroundStyle(colour)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(colour.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// The main button: always full colour, never grey.
struct MainButtonStyle: ButtonStyle {
    var colour: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(colour.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
    }
}

/// A smaller coloured button: picture + word in the colour, on a soft ground of that colour.
struct ChipButtonStyle: ButtonStyle {
    var colour: Color
    var on = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .foregroundStyle(on ? Color.white : colour)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background((on ? colour : colour.opacity(configuration.isPressed ? 0.25 : 0.14)), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
    }
}

/// A letter in a little rounded square: known keys of a lesson, weak keys …
struct KeyChip: View {
    var text: String
    var colour: Color
    var filled = false
    var size: CGFloat = 24
    var dashed = false
    var textColour: Color? = nil

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.55, weight: .bold, design: .rounded))
            .frame(width: size, height: size)
            .foregroundStyle(textColour ?? (filled ? Color.white : colour))
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(dashed ? Color.clear : (filled ? colour : colour.opacity(0.18)))
            )
            .overlay {
                if dashed {
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])).foregroundStyle(colour.opacity(0.7))
                }
            }
    }
}

/// Stars of a lesson: filled amber up to `count`, faint after.
struct Stars: View {
    var count: Int
    var size: CGFloat = 12
    var body: some View {
        HStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { i in
                AppMarkView(.star, size: size, colour: i < count ? Color(hex: 0xE0A800) : Color.secondary.opacity(0.35))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(count) of 3 stars")
    }
}

/// A slim round bar with the figure right beside its name: "Fri 33 ━━━━━━".
struct BarRow: View {
    var name: String
    var value: Double
    var maxValue: Double
    var label: String
    var colour: Color
    var strong = false
    var nameWidth: CGFloat = 34

    var body: some View {
        HStack(spacing: 8) {
            Text(name).font(.caption).foregroundStyle(.secondary).frame(width: nameWidth, alignment: .leading)
            Text(label).font(.caption.weight(.semibold)).monospacedDigit().fixedSize()
            GeometryReader { g in
                Capsule().fill(colour.opacity(strong ? 1 : 0.55))
                    .frame(width: max(4, g.size.width * CGFloat(min(1, value / max(maxValue, 0.001)))), height: 7)
                    .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 12)
        }
    }
}

/// A switch drawn by the app (on = full colour).
struct PillToggleStyle: ToggleStyle {
    var colour: Color
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? colour : Color.secondary.opacity(0.3)).frame(width: 34, height: 20)
                    Circle().fill(Color.white).frame(width: 16, height: 16).padding(2).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                }
                .animation(.easeOut(duration: 0.15), value: configuration.isOn)
                configuration.label.font(.callout)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A slider drawn by the app: a slim bar in colour and a white knob.
struct ColourSlider: View {
    @Binding var value: Double
    var colour: Color
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(colour.opacity(0.2)).frame(height: 6)
                Capsule().fill(colour).frame(width: max(6, w * value), height: 6)
                Circle().fill(Color.white).frame(width: 18, height: 18).shadow(color: .black.opacity(0.25), radius: 1.5, y: 0.5)
                    .offset(x: max(0, min(w - 18, w * value - 9)))
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in value = max(0, min(1, v.location.x / max(1, w))) })
        }
        .frame(height: 20)
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100)) percent")
        .accessibilityAdjustableAction { d in value = max(0, min(1, value + (d == .increment ? 0.1 : -0.1))) }
    }
}

extension Double {
    var wpmText: String { String(Int(self.rounded())) }
    var percentText: String { String(Int((self * 100).rounded(.down))) + " %" }
}

/// A page that scrolls — except in picture mode, where the picture maker cannot draw a scroll view.
struct PageScroll<Content: View>: View {
    @Environment(AppModel.self) private var model
    @ViewBuilder var content: () -> Content
    var body: some View {
        if model.pictureMode {
            VStack(spacing: 0) { content() }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxHeight: .infinity, alignment: .top)
                .clipped()
        } else {
            ScrollView { content() }
        }
    }
}

extension View {
    /// The pale wash of a part's colour behind a page.
    func pageBackground(_ part: Part) -> some View {
        background(part.colour.opacity(0.035))
    }
}
