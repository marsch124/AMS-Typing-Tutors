import SwiftUI
import TypingCore

/// How the keyboard is coloured.
enum KeyboardStyle {
    /// Lessons and practice: every key tinted by its finger (known keys stronger), the next key in full colour,
    /// the key just pressed flashes (red when it was wrong), new keys of a lesson get a dashed edge.
    case guide(next: KeyStroke?, known: Set<String>?, new: Set<String>, pressed: UInt16?, wrong: UInt16?)
    /// Statistics: the more a key was missed, the stronger its red.
    case heat([String: KeyStat])
}

/// A Mac keyboard drawn with the Mac's own layout (labels from the keyboard set in System Settings).
struct KeyboardView: View {
    var layout: KeyboardLayout
    var style: KeyboardStyle
    /// Total width in key units: 14.5 keys wide like a Mac keyboard.
    static let units: CGFloat = 14.5
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { g in
            let u = min(g.size.width / Self.units, 52)
            let gap = max(2, u * 0.09)
            VStack(spacing: gap) {
                row(0, u: u, gap: gap, lead: [], trail: [("delete", 1.5)])
                row(1, u: u, gap: gap, lead: [("tab", 1.5)], trail: [("return", 1.0)])
                row(2, u: u, gap: gap, lead: [("caps", 1.75)], trail: [("", 0.75)])
                row(3, u: u, gap: gap, lead: [("shift", 1.25)], trail: [("shift", 2.25)], shiftRow: true)
                spaceRow(u: u, gap: gap)
            }
            .frame(width: u * Self.units, alignment: .center)
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(Self.units / 5.45, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("keyboard")
    }

    // MARK: Rows

    private func row(_ r: Int, u: CGFloat, gap: CGFloat, lead: [(String, CGFloat)], trail: [(String, CGFloat)], shiftRow: Bool = false) -> some View {
        let keys = layout.row(r)
        return HStack(spacing: gap) {
            ForEach(Array(lead.enumerated()), id: \.offset) { _, m in
                modifierKey(m.0, width: m.1 * u - gap, height: u - gap, lit: shiftRow ? shiftLit(left: true) : nil)
            }
            ForEach(keys) { k in key(k, u: u, gap: gap) }
            ForEach(Array(trail.enumerated()), id: \.offset) { _, m in
                modifierKey(m.0, width: m.1 * u - gap + (r == 1 ? 0 : 0), height: u - gap, lit: shiftRow ? shiftLit(left: false) : nil)
            }
        }
        .frame(height: u - gap)
    }

    private func spaceRow(u: CGFloat, gap: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(["fn", "control", "option", "command"], id: \.self) { n in
                modifierKey(n == "command" ? "cmd" : (n == "option" ? "opt" : (n == "control" ? "ctrl" : n)), width: (n == "command" ? 1.25 : 1) * u - gap, height: u - gap, lit: nil)
            }
            if let space = layout.key(code: 49) { key(space, u: u, gap: gap, width: 5) }
            ForEach(["cmd", "opt"], id: \.self) { n in
                modifierKey(n, width: (n == "cmd" ? 1.25 : 1) * u - gap, height: u - gap, lit: nil)
            }
            modifierKey("", width: 3 * u - gap, height: u - gap, lit: nil).opacity(0.5)
        }
        .frame(height: u - gap)
    }

    // MARK: Keys

    private func key(_ k: KeyCap, u: CGFloat, gap: CGFloat, width: CGFloat? = nil) -> some View {
        let look = keyLook(k)
        let w = (width ?? k.width) * u - gap
        return ZStack {
            RoundedRectangle(cornerRadius: u * 0.16, style: .continuous).fill(look.fill)
            RoundedRectangle(cornerRadius: u * 0.16, style: .continuous)
                .strokeBorder(look.edge, style: StrokeStyle(lineWidth: look.dashed ? 1.6 : 1, dash: look.dashed ? [3, 2] : []))
            Text(k.code == 49 ? "" : k.label)
                .font(.system(size: u * 0.34, weight: look.bold ? .bold : .medium, design: .rounded))
                .foregroundStyle(look.text)
            if k.isHomeBump {
                Capsule().fill(look.text.opacity(0.6)).frame(width: u * 0.24, height: 2).offset(y: u * 0.27)
            }
        }
        .frame(width: w, height: u - gap)
        .shadow(color: look.glow, radius: look.glow == .clear ? 0 : u * 0.18)
        .scaleEffect(look.pressed ? 0.94 : 1)
        .animation(.easeOut(duration: 0.08), value: look.pressed)
        .accessibilityElement()
        .accessibilityLabel(k.code == 49 ? "space" : k.label)
        .accessibilityIdentifier("key-\(k.code)")
    }

    private func modifierKey(_ name: String, width: CGFloat, height: CGFloat, lit: Color?) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: height * 0.16, style: .continuous).fill(lit ?? plainFill)
            RoundedRectangle(cornerRadius: height * 0.16, style: .continuous).strokeBorder(lit ?? plainEdge, lineWidth: 1)
            Text(name).font(.system(size: height * 0.24, weight: lit == nil ? .regular : .bold)).foregroundStyle(lit == nil ? Color.secondary : Color.white)
        }
        .frame(width: max(2, width), height: height)
        .shadow(color: lit?.opacity(0.5) ?? .clear, radius: lit == nil ? 0 : height * 0.18)
    }

    private var plainFill: Color { scheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.035) }
    private var plainEdge: Color { scheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.10) }

    private func shiftLit(left: Bool) -> Color? {
        guard case .guide(let next, _, _, _, _) = style, let n = next, let f = n.shiftFinger else { return nil }
        return (f.isLeft == left) ? f.colour : nil
    }

    private struct KeyLook {
        var fill: Color, edge: Color, text: Color
        var glow: Color = .clear
        var dashed = false, bold = false, pressed = false
    }

    private func keyLook(_ k: KeyCap) -> KeyLook {
        let f = k.finger.colour
        let label = k.base.lowercased()
        switch style {
        case .guide(let next, let known, let new, let pressed, let wrong):
            let isKnown = known?.contains(label) ?? true
            var look = KeyLook(fill: f.opacity(isKnown ? 0.20 : 0.07), edge: f.opacity(isKnown ? 0.40 : 0.18),
                               text: isKnown ? Color.primary : Color.secondary.opacity(0.6))
            if new.contains(label) { look.dashed = true; look.edge = f; look.bold = true }
            if let n = next, n.key.code == k.code {
                look.fill = f; look.edge = f; look.text = .white; look.glow = f.opacity(0.55); look.bold = true
            }
            if pressed == k.code { look.pressed = true }
            if wrong == k.code { look.fill = .mistake; look.edge = .mistake; look.text = .white; look.pressed = true }
            return look
        case .heat(let stats):
            guard let s = stats[label], s.hits > 0 else {
                return KeyLook(fill: plainFill, edge: plainEdge, text: .secondary)
            }
            let miss = min(1, (1 - s.accuracy) * 6)   // 17 % missed = full red
            return KeyLook(fill: Color.mistake.opacity(0.08 + 0.75 * miss), edge: Color.mistake.opacity(0.2 + 0.6 * miss),
                           text: miss > 0.55 ? .white : .primary, bold: miss > 0.3)
        }
    }
}
