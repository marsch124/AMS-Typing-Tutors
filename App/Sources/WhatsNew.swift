import SwiftUI

/// One version in "What's new".
struct Release: Identifiable {
    var version: String
    var date: String
    var title: String
    var items: [String]
    var id: String { version }
}

/// Settings › What's new: every version, newest first.
struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("What's new").font(.title2.weight(.bold))
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(MainButtonStyle(colour: Part.learn.colour))
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("whatsNewDone")
            }
            .padding(14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Release.all) { r in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(r.version).font(.title3.weight(.bold)).foregroundStyle(Part.learn.colour)
                                Text(r.date).font(.callout).foregroundStyle(.secondary)
                            }
                            Text(r.title).font(.headline)
                            GuideLines(lines: r.items)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
        }
        .frame(width: 640, height: 600)
    }
}
