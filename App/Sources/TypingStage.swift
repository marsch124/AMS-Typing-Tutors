import AppKit
import SwiftUI
import TypingCore

/// The text to type, three lines at a time. Typed letters are dark, letters still to come are pale, a letter
/// whose first press was wrong stays red and underlined. The cursor glides and takes the colour of the finger
/// that types the next letter; in a Ghost race a faint second cursor shows your best run.
struct TypingStage: View {
    var run: TypingRun
    var layout: KeyboardLayout
    var ghost: Int? = nil
    var fontSize: CGFloat = 24
    var visibleLines = 3
    var onLineChange: ((Int) -> Void)? = nil

    private var font: NSFont { NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular) }
    private var charWidth: CGFloat { ("M" as NSString).size(withAttributes: [.font: font]).width }
    private var lineHeight: CGFloat { (fontSize * 1.6).rounded() }

    var body: some View {
        GeometryReader { g in
            let cols = max(10, Int(g.size.width / charWidth))
            let lines = Self.wrap(run.target, columns: cols)
            let current = Self.line(of: run.position, in: lines)
            let first = max(0, min(current - 1, lines.count - visibleLines))
            let shown = Array(lines.indices.dropFirst(first).prefix(visibleLines))
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(shown, id: \.self) { i in
                        Text(attributed(lines[i]))
                            .font(.system(size: fontSize, design: .monospaced))
                            .lineLimit(1)
                            .fixedSize()
                            .frame(height: lineHeight, alignment: .leading)
                    }
                }
                if let ghost, ghost < run.target.count, ghost > run.position {
                    caret(at: ghost, lines: lines, first: first, colour: Color.secondary.opacity(0.45), width: 2)
                }
                if !run.isFinished {
                    caret(at: run.position, lines: lines, first: first, colour: caretColour, width: 3)
                        .animation(.easeOut(duration: 0.09), value: run.position)
                }
            }
            .onChange(of: current) { _, new in onLineChange?(new) }
        }
        .frame(height: lineHeight * CGFloat(visibleLines))
        .accessibilityElement()
        // The label is the text still to type, so VoiceOver (and the screen test) can read what comes next.
        .accessibilityLabel(String(run.target.dropFirst(run.position).prefix(40)))
        .accessibilityIdentifier("typingText")
    }

    private var caretColour: Color {
        if run.lastWrong != nil { return .mistake }
        guard let ch = run.expected, let s = layout.stroke(for: ch) else { return Part.learn.colour }
        return s.finger.colour
    }

    private func caret(at pos: Int, lines: [Range<Int>], first: Int, colour: Color, width: CGFloat) -> some View {
        let li = Self.line(of: pos, in: lines)
        let col = pos - (lines.indices.contains(li) ? lines[li].lowerBound : 0)
        return RoundedRectangle(cornerRadius: 1.5)
            .fill(colour)
            .frame(width: width, height: fontSize * 1.2)
            .offset(x: CGFloat(col) * charWidth - width / 2, y: CGFloat(li - first) * lineHeight + (lineHeight - fontSize * 1.2) / 2)
    }

    private func attributed(_ r: Range<Int>) -> AttributedString {
        var out = AttributedString()
        for i in r {
            let ch = run.target[i]
            var piece = AttributedString(String(ch))
            if i < run.position {
                if run.missed.contains(i) {
                    piece.foregroundColor = .mistake
                    piece.underlineStyle = Text.LineStyle(pattern: .solid, color: .mistake)
                } else {
                    piece.foregroundColor = .primary
                }
            } else if i == run.position, run.lastWrong != nil {
                piece.foregroundColor = .mistake
                piece.backgroundColor = Color.mistake.opacity(0.15)
            } else {
                piece.foregroundColor = Color.secondary.opacity(0.55)
            }
            out += piece
        }
        return out
    }

    /// Splits the text into lines of at most `columns` characters, breaking after spaces.
    static func wrap(_ chars: [Character], columns: Int) -> [Range<Int>] {
        var lines: [Range<Int>] = []
        var start = 0
        while start < chars.count {
            var end = min(chars.count, start + columns)
            if end < chars.count {
                if let space = chars[start..<end].lastIndex(of: " "), space > start { end = space + 1 }
            }
            lines.append(start..<end)
            start = end
        }
        return lines.isEmpty ? [0..<0] : lines
    }

    static func line(of pos: Int, in lines: [Range<Int>]) -> Int {
        if let i = lines.firstIndex(where: { $0.contains(pos) }) { return i }
        return max(0, lines.count - 1)
    }
}

/// Two hands seen from above. The finger to use is filled with its colour; every fingertip carries its colour dot.
struct HandsView: View {
    var active: Set<Finger>
    var height: CGFloat = 92
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: height * 0.7) {
            hand(left: true)
            hand(left: false)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(active.isEmpty ? "Hands" : "Use the " + active.filter { $0 != .thumb || active.count == 1 }.map(\.name).joined(separator: " and "))
        .accessibilityIdentifier("hands")
    }

    private var skin: Color { scheme == .dark ? Color(hex: 0x3A3632) : Color(hex: 0xF7EFE7) }
    private var edge: Color { scheme == .dark ? Color(hex: 0x8A7E72) : Color(hex: 0xC4B2A0) }

    /// Finger places on a 140 × 112 drawing: (finger, x, top).
    private func fingers(left: Bool) -> [(Finger, CGFloat, CGFloat)] {
        left ? [(.leftPinky, 22, 34), (.leftRing, 41, 16), (.leftMiddle, 60, 10), (.leftIndex, 79, 18)]
             : [(.rightIndex, 61, 18), (.rightMiddle, 80, 10), (.rightRing, 99, 16), (.rightPinky, 118, 34)]
    }

    private func hand(left: Bool) -> some View {
        let s = height / 112
        return ZStack(alignment: .topLeading) {
            // Thumb, angled towards the middle.
            let thumbX: CGFloat = left ? 108 : 32
            let thumbOn = active.contains(.thumb)
            Capsule()
                .fill(thumbOn ? Finger.thumb.colour : skin)
                .overlay(Capsule().stroke(thumbOn ? Finger.thumb.colour : edge, lineWidth: 1.9 * s))
                .frame(width: 16 * s, height: 44 * s)
                .rotationEffect(.degrees(left ? -40 : 40))
                .offset(x: (thumbX - 8) * s, y: 44 * s)
            ForEach(fingers(left: left), id: \.0) { f, x, top in
                let on = active.contains(f)
                ZStack(alignment: .top) {
                    Capsule().fill(on ? f.colour : skin)
                    Capsule().stroke(on ? f.colour : edge, lineWidth: 1.9 * s)
                    Circle().fill(on ? Color.white : f.colour).frame(width: 7.2 * s, height: 7.2 * s).padding(.top, 5.4 * s)
                }
                .frame(width: 16 * s, height: (78 - top) * s)
                .offset(x: (x - 8) * s, y: top * s)
            }
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(skin)
                .overlay(RoundedRectangle(cornerRadius: 22 * s, style: .continuous).stroke(edge, lineWidth: 1.9 * s))
                .frame(width: 86 * s, height: 50 * s)
                .offset(x: (left ? 14 : 40) * s, y: 58 * s)
        }
        .frame(width: 140 * s, height: 112 * s, alignment: .topLeading)
        .scaleEffect(x: 1, y: 1)
    }
}
