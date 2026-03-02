import SwiftUI
import HighlightSwift

struct HighlightedLineText: View {
    let text: String
    let highlight: CharChangeRange?
    let color: Color
    let language: HighlightLanguage?

    @Environment(\.colorScheme) private var colorScheme
    @State private var syntaxAttributed: AttributedString?

    init(text: String, highlight: CharChangeRange?, color: Color, language: HighlightLanguage? = nil) {
        self.text = text
        self.highlight = highlight
        self.color = color
        self.language = language
    }

    var body: some View {
        Text(displayText)
            .font(.system(.body, design: .monospaced))
            .textSelection(.enabled)
            .task(id: SyntaxTaskID(text: text, language: language, isDark: colorScheme == .dark)) {
                await loadSyntaxHighlighting()
            }
    }

    private var displayText: AttributedString {
        var result = syntaxAttributed ?? AttributedString(text)
        if let highlight,
           let range = stringRange(from: highlight, in: text),
           highlight.length > 0 {
            let attrStart = AttributedString.Index(range.lowerBound, within: result)
            let attrEnd = AttributedString.Index(range.upperBound, within: result)
            if let attrStart, let attrEnd {
                result[attrStart..<attrEnd].backgroundColor = color.opacity(0.45)
            }
        }
        return result
    }

    private func loadSyntaxHighlighting() async {
        guard let language else {
            syntaxAttributed = nil
            return
        }
        let isDark = colorScheme == .dark
        let highlighted = await SyntaxHighlighter.shared.highlightedLine(text, language: language, isDark: isDark)
        syntaxAttributed = highlighted
    }

    private func stringRange(from change: CharChangeRange, in text: String) -> Range<String.Index>? {
        guard change.start >= 0, change.length >= 0 else { return nil }
        guard let start = text.index(text.startIndex, offsetBy: change.start, limitedBy: text.endIndex) else {
            return nil
        }
        guard let end = text.index(start, offsetBy: change.length, limitedBy: text.endIndex) else {
            return nil
        }
        return start..<end
    }
}

private struct SyntaxTaskID: Equatable {
    let text: String
    let language: HighlightLanguage?
    let isDark: Bool
}
