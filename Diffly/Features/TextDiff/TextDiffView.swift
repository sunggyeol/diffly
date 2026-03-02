import SwiftUI
import HighlightSwift

struct TextDiffView: View {
    @EnvironmentObject private var appModel: AppModel

    private var detectedLanguage: HighlightLanguage? {
        // Try left title first, then right
        if let lang = SyntaxHighlighter.detectLanguage(from: appModel.leftTextTitle) {
            return lang
        }
        return SyntaxHighlighter.detectLanguage(from: appModel.rightTextTitle)
    }

    var body: some View {
        VStack(spacing: 0) {
            controls
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

            Divider()

            editors
                .frame(height: 180)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

            Divider()

            if appModel.textRows.isEmpty {
                ContentUnavailableView(
                    "No Diff Yet",
                    systemImage: "doc.on.doc",
                    description: Text("Open files or paste from clipboard to begin.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        let language = detectedLanguage
                        if appModel.diffOptions.viewMode == .sideBySide {
                            ForEach(appModel.textRows) { row in
                                SideBySideDiffRowView(row: row, language: language) {
                                    appModel.applyRightToLeft(row: row)
                                } applyLeftToRight: {
                                    appModel.applyLeftToRight(row: row)
                                }
                            }
                        } else {
                            ForEach(appModel.textRows) { row in
                                UnifiedDiffRowView(row: row, language: language)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
            }
        }
        .navigationTitle("Text Diff")
        .onChange(of: appModel.diffOptions) { _, _ in
            appModel.applyOptionChanges()
        }
        .onChange(of: appModel.leftText) { _, _ in
            appModel.recomputeTextDiff()
        }
        .onChange(of: appModel.rightText) { _, _ in
            appModel.recomputeTextDiff()
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                appModel.chooseTextFilePairAndCompare()
            } label: {
                Label("Open Files", systemImage: "doc.on.doc")
            }

            Picker("View", selection: $appModel.diffOptions.viewMode) {
                ForEach(DiffViewMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 200)

            Spacer()

            if appModel.isTextDiffRunning {
                ProgressView()
                    .controlSize(.small)
            }

            if appModel.textChangedLineCount > 0 {
                Text("\(appModel.textChangedLineCount) changes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Menu {
                Button("Paste as Left") {
                    appModel.useClipboardAsLeft()
                }
                Button("Paste as Right") {
                    appModel.useClipboardAsRight()
                }
                Divider()
                Button("Swap Sides") {
                    let oldLeft = appModel.leftText
                    let oldRight = appModel.rightText
                    let oldLeftTitle = appModel.leftTextTitle
                    let oldRightTitle = appModel.rightTextTitle
                    appModel.leftText = oldRight
                    appModel.rightText = oldLeft
                    appModel.leftTextTitle = oldRightTitle
                    appModel.rightTextTitle = oldLeftTitle
                    appModel.recomputeTextDiff()
                }
                Divider()
                Toggle("Ignore Whitespace", isOn: $appModel.diffOptions.ignoreWhitespace)
                Toggle("Ignore Line Endings", isOn: $appModel.diffOptions.ignoreLineEndings)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    private var editors: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(appModel.leftTextTitle)
                    .font(.headline)
                TextEditor(text: $appModel.leftText)
                    .font(.system(.body, design: .monospaced))
                    .padding(6)
                    .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(appModel.rightTextTitle)
                    .font(.headline)
                TextEditor(text: $appModel.rightText)
                    .font(.system(.body, design: .monospaced))
                    .padding(6)
                    .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

private struct SideBySideDiffRowView: View {
    let row: DiffRow
    let language: HighlightLanguage?
    let applyRightToLeft: () -> Void
    let applyLeftToRight: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            lineCell(
                lineNumber: row.leftLineNumber,
                text: row.leftText,
                highlight: row.leftHighlight,
                tint: leftTint,
                tinted: leftTintOpacity > 0
            )

            VStack(spacing: 4) {
                if row.kind.isChanged {
                    Button {
                        applyRightToLeft()
                    } label: {
                        Image(systemName: "arrow.left")
                    }
                    .buttonStyle(.plain)
                    .help("Apply right side to left")

                    Button {
                        applyLeftToRight()
                    } label: {
                        Image(systemName: "arrow.right")
                    }
                    .buttonStyle(.plain)
                    .help("Apply left side to right")
                }
            }
            .frame(width: 16)

            lineCell(
                lineNumber: row.rightLineNumber,
                text: row.rightText,
                highlight: row.rightHighlight,
                tint: rightTint,
                tinted: rightTintOpacity > 0
            )
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(rowBackground)
    }

    private var leftTint: Color {
        switch row.kind {
        case .removed, .modified:
            return .red
        case .unchanged, .added:
            return .clear
        }
    }

    private var rightTint: Color {
        switch row.kind {
        case .added, .modified:
            return .green
        case .unchanged, .removed:
            return .clear
        }
    }

    private var leftTintOpacity: Double {
        switch row.kind {
        case .removed, .modified:
            return 0.12
        case .unchanged, .added:
            return 0
        }
    }

    private var rightTintOpacity: Double {
        switch row.kind {
        case .added, .modified:
            return 0.12
        case .unchanged, .removed:
            return 0
        }
    }

    private var rowBackground: Color {
        switch row.kind {
        case .added:
            return .green.opacity(0.09)
        case .removed:
            return .red.opacity(0.09)
        case .modified:
            return .yellow.opacity(0.12)
        case .unchanged:
            return .clear
        }
    }

    private func lineCell(lineNumber: Int?, text: String, highlight: CharChangeRange?, tint: Color, tinted: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(lineNumber.map(String.init) ?? "")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .trailing)

            HighlightedLineText(text: text, highlight: highlight, color: tint, language: language)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(tinted ? tint.opacity(0.12) : Color.clear)
    }
}

private struct UnifiedDiffRowView: View {
    let row: DiffRow
    let language: HighlightLanguage?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            switch row.kind {
            case .unchanged:
                unifiedLine(prefix: " ", text: row.leftText, tint: .clear)
            case .added:
                unifiedLine(prefix: "+", text: row.rightText, tint: .green)
            case .removed:
                unifiedLine(prefix: "-", text: row.leftText, tint: .red)
            case .modified:
                unifiedLine(prefix: "-", text: row.leftText, tint: .red)
                unifiedLine(prefix: "+", text: row.rightText, tint: .green)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(
            row.kind == .unchanged ? Color.clear : Color.yellow.opacity(0.08)
        )
    }

    private func unifiedLine(prefix: String, text: String, tint: Color) -> some View {
        let tinted = prefix != " "
        return HStack(alignment: .top, spacing: 8) {
            Text(prefix)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(tinted ? tint : .secondary)
                .frame(width: 16)
            HighlightedLineText(text: text, highlight: nil, color: tint, language: language)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 1)
        .background(tinted ? tint.opacity(0.12) : Color.clear)
    }
}
