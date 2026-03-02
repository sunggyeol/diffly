import SwiftUI

struct QuickDiffView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quick Diff")
                .font(.largeTitle.bold())
            Text("Capture two clipboard snapshots or choose files to open a comparison immediately.")
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button("Capture Clipboard A") {
                    appModel.captureClipboardA()
                }
                Button("Capture Clipboard B") {
                    appModel.captureClipboardB()
                }
                Button("Compare Captured") {
                    appModel.compareCapturedClipboards()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
            }

            HStack(spacing: 12) {
                Button("Use Clipboard as Left") {
                    appModel.useClipboardAsLeft()
                }
                Button("Use Clipboard as Right") {
                    appModel.useClipboardAsRight()
                }
                Button("Compare Two Files") {
                    appModel.chooseTextFilePairAndCompare()
                }
            }

            GroupBox("Captured Snapshots") {
                VStack(alignment: .leading, spacing: 10) {
                    snapshotRow(label: "Snapshot A", value: appModel.clipboardSnapshotA)
                    snapshotRow(label: "Snapshot B", value: appModel.clipboardSnapshotB)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }

            Spacer()
        }
        .padding(24)
    }

    @ViewBuilder
    private func snapshotRow(label: String, value: String?) -> some View {
        let preview = value.map { String($0.prefix(140)) } ?? "Not captured"
        HStack(alignment: .top) {
            Text(label)
                .font(.headline)
                .frame(width: 100, alignment: .leading)
            Text(preview)
                .foregroundStyle(value == nil ? .secondary : .primary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
