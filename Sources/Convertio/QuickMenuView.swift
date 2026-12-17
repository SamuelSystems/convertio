import SwiftUI
import ConvertioCore

struct QuickMenuView: View {
    let formats: [Format]
    let onDrop: (Format) -> Void

    private var sections: [(String, [Format])] {
        var seen: [String] = []
        for f in formats where !seen.contains(f.section) { seen.append(f.section) }
        return seen.map { s in (s, formats.filter { $0.section == s }) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(sections, id: \.0) { title, items in
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.caption.bold()).foregroundStyle(.secondary)
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 6), count: 4), spacing: 6) {
                        ForEach(items) { f in Tile(format: f, onDrop: onDrop) }
                    }
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .fixedSize()
    }
}

private struct Tile: View {
    let format: Format
    let onDrop: (Format) -> Void
    @State private var hover = false

    var body: some View {
        Text(format.label)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .frame(width: 64, height: 48)
            .background(hover ? Color.accentColor : Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(hover ? Color.white : Color.primary)
            .scaleEffect(hover ? 1.08 : 1)
            .animation(.easeOut(duration: 0.12), value: hover)
            .onDrop(of: [.fileURL], isTargeted: $hover) { _ in onDrop(format); return true }
    }
}
