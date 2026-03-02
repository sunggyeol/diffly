import SwiftUI

struct JSONDiffView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(spacing: 0) {
            controls
                .padding(.horizontal, 20)
                .padding(.vertical, 14)

            Divider()

            HSplitView {
                jsonEditor(title: "Left JSON", text: $appModel.leftJSONText)
                jsonEditor(title: "Right JSON", text: $appModel.rightJSONText)
            }
            .frame(height: 220)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            Divider()

            if appModel.isJSONDiffRunning {
                ProgressView("Comparing JSON…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if appModel.jsonDiffs.isEmpty {
                ContentUnavailableView(
                    "No JSON Changes",
                    systemImage: "checkmark.seal",
                    description: Text("Inputs are equal or not compared yet.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(appModel.jsonDiffs) { diff in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(diff.path)
                                .font(.system(.body, design: .monospaced))
                            Spacer()
                            Text(diff.kind.title)
                                .font(.caption)
                                .foregroundStyle(color(for: diff.kind))
                        }

                        HStack(spacing: 12) {
                            Text("L: \\(diff.leftValue)")
                                .lineLimit(1)
                                .foregroundStyle(.secondary)
                            Text("R: \\(diff.rightValue)")
                                .lineLimit(1)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("JSON Diff")
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                appModel.chooseJSONFilesAndCompare()
            } label: {
                Label("Open Files", systemImage: "doc.on.doc")
            }

            Button {
                appModel.formatJSONInputs()
            } label: {
                Label("Compare", systemImage: "arrow.left.arrow.right")
            }
            .keyboardShortcut(.return, modifiers: .command)

            Spacer()

            if appModel.jsonDiffs.count > 0 {
                Text("\(appModel.jsonDiffs.count) changes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Menu {
                Button("Compare Without Formatting") {
                    appModel.compareJSON()
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    private func jsonEditor(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            TextEditor(text: text)
                .font(.system(.body, design: .monospaced))
                .padding(6)
                .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func color(for kind: JSONDiffKind) -> Color {
        switch kind {
        case .added:
            return .green
        case .removed:
            return .red
        case .changedType:
            return .orange
        case .changedValue:
            return .yellow
        case .unchanged:
            return .secondary
        }
    }
}
