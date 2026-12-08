import SwiftUI
import TypingCore
import AMSIcons

/// One part of "How it works": a title, one picture of the real screen (day and night, invented values),
/// numbered circles on busy pictures, and a few lines of one sentence each.
struct GuidePart: Identifiable {
    var title: String
    /// Base name of the picture in Resources/Guide: "guide-<picture>-day.png" / "-night.png". Nil = lines only.
    var picture: String?
    /// Numbered circles: number and place on the picture (0…1 from the top left).
    var marks: [(Int, CGPoint)] = []
    /// One sentence each. Lines of a picture with circles start with the circle's number: "1 …".
    var lines: [String]
    var id: String { title }
}

/// Settings › How it works.
struct GuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: GuidePart?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("How it works").font(.title2.weight(.bold))
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(MainButtonStyle(colour: Part.learn.colour))
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("guideDone")
            }
            .padding(14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Link("Course: learn it with a practice screen", destination: URL(string: "https://claude.ai/artifact/DjhmuD3iMGdnATN3XF7VBG")!)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Part.learn.colour)
                        .accessibilityIdentifier("guide-course")
                    ForEach(GuidePart.all) { part in section(part) }
                    SignsSection()
                }
                .padding(16)
            }
        }
        .frame(width: 760, height: 680)
        .sheet(item: $zoom) { p in GuideZoom(part: p) }
    }

    private func section(_ p: GuidePart) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(p.title).font(.title3.weight(.bold))
            if let pic = p.picture {
                VStack(spacing: 4) {
                    GuidePicture(name: pic, marks: p.marks, width: 520)
                        .onTapGesture { zoom = p }
                    Button { zoom = p } label: { Text("Click to see it bigger").font(.caption.weight(.semibold)) }
                        .buttonStyle(ChipButtonStyle(colour: Part.learn.colour))
                }
            }
            GuideLines(lines: p.lines)
        }
    }
}

/// A guide picture by day or by night (it follows the Mac's look), with its numbered circles.
struct GuidePicture: View {
    var name: String
    var marks: [(Int, CGPoint)]
    var width: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let file = "guide-\(name)-\(scheme == .dark ? "night" : "day")"
        if let url = Bundle.main.url(forResource: file, withExtension: "png"), let img = NSImage(contentsOf: url) {
            let h = width * img.size.height / max(1, img.size.width)
            Image(nsImage: img)
                .resizable()
                .frame(width: width, height: h)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.primary.opacity(0.15)))
                .overlay(alignment: .topLeading) {
                    ForEach(marks, id: \.0) { n, p in
                        GuideNumber(n: n).position(x: p.x * width, y: p.y * h)
                    }
                }
                .frame(maxWidth: .infinity)
        }
    }
}

/// A numbered circle: black by day, white by night.
struct GuideNumber: View {
    var n: Int
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Text("\(n)")
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(scheme == .dark ? Color.black : Color.white)
            .frame(width: 20, height: 20)
            .background(scheme == .dark ? Color.white : Color.black, in: Circle())
            .overlay(Circle().stroke(scheme == .dark ? Color.black : Color.white, lineWidth: 1.5))
    }
}

/// The lines under a picture; a line that starts with a number gets that number's circle.
struct GuideLines: View {
    var lines: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    let parts = line.split(separator: " ", maxSplits: 1)
                    if parts.count == 2, let n = Int(parts[0]) {
                        GuideNumber(n: n).scaleEffect(0.85)
                        Text(String(parts[1]))
                    } else {
                        Circle().fill(Color.secondary.opacity(0.5)).frame(width: 5, height: 5).padding(.horizontal, 3)
                        Text(line)
                    }
                }
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A guide part one and a half times bigger, in its own sheet.
struct GuideZoom: View {
    var part: GuidePart
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(part.title).font(.title3.weight(.bold))
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(MainButtonStyle(colour: Part.learn.colour)).keyboardShortcut(.cancelAction)
            }
            if let pic = part.picture { GuidePicture(name: pic, marks: part.marks, width: 780) }
            GuideLines(lines: part.lines)
        }
        .padding(16)
        .frame(width: 820)
    }
}

/// "Signs in this app": every mark and colour that means something, each in a few plain words.
struct SignsSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Signs in this app").font(.title3.weight(.bold))
            sign(AnyView(HStack(spacing: 2) { ForEach(Finger.allCases, id: \.self) { f in Circle().fill(f.colour).frame(width: 9, height: 9) } }),
                 "Key, hand and cursor colours: which finger types the key — one colour per finger.")
            sign(AnyView(KeyChip(text: "A", colour: Finger.leftPinky.colour, filled: true, size: 22)), "A key in full colour: the next key to press.")
            sign(AnyView(KeyChip(text: "E", colour: Finger.leftMiddle.colour, size: 22, dashed: true)), "A dashed key: a new key of this lesson.")
            sign(AnyView(KeyChip(text: "Q", colour: .secondary, size: 22).opacity(0.5)), "A pale key: not learnt yet in the course.")
            sign(AnyView(Text("s").font(.system(size: 18, design: .monospaced)).foregroundStyle(Color.mistake).underline(color: .mistake)),
                 "A red, underlined letter: your first press there was wrong. Red always means a mistake.")
            sign(AnyView(RoundedRectangle(cornerRadius: 1.5).fill(Finger.leftPinky.colour).frame(width: 3, height: 20)),
                 "The cursor: where you type next, in the colour of the finger to use (red after a wrong key).")
            sign(AnyView(RoundedRectangle(cornerRadius: 1.5).fill(Color.secondary.opacity(0.45)).frame(width: 2, height: 20)),
                 "A faint second cursor: the ghost of your best run (Ghost race).")
            sign(AnyView(Stars(count: 2, size: 14)), "Stars: one for the target speed at 95 % accuracy, two and three for faster and surer.")
            sign(AnyView(AppMarkView(.lock, size: 16).foregroundStyle(.secondary)), "A lock: the lesson opens once the one before has a star.")
            sign(AnyView(AppMarkView(.typingFlame, size: 16).foregroundStyle(Part.today.colour)), "The flame and its number: days in a row with your daily goal reached.")
            sign(AnyView(Circle().trim(from: 0, to: 0.6).stroke(Part.today.colour, lineWidth: 3).frame(width: 16, height: 16).rotationEffect(.degrees(-90))),
                 "The ring: minutes typed today out of your daily goal.")
            sign(AnyView(KeyChip(text: "K", colour: .mistake, filled: true, size: 22).opacity(0.7)),
                 "Statistics keyboard: the redder a key, the more often it was missed.")
            sign(AnyView(HStack(spacing: 2) { ForEach([Part.today, .learn, .practice, .arcade, .statistics], id: \.self) { p in RoundedRectangle(cornerRadius: 2).fill(p.colour).frame(width: 9, height: 9) } }),
                 "Card and heading colours only tell the parts and cards apart: Today orange, Learn blue, Practice green, Arcade purple, Statistics pink.")
            sign(AnyView(GuideNumber(n: 1)), "Numbered circles in this guide point to the lines with the same number.")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("signs")
    }

    private func sign(_ mark: AnyView, _ text: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            mark.frame(width: 96, alignment: .center)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}
