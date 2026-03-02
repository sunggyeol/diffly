import SwiftUI

struct QuickDiffMenuView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("Capture Clipboard A") {
                appModel.captureClipboardA()
            }
            Button("Capture Clipboard B") {
                appModel.captureClipboardB()
            }
            Divider()
            Button("Compare Captured Snapshots") {
                appModel.compareCapturedClipboards()
            }
            Button("Compare Latest Clipboard") {
                appModel.compareLatestClipboard()
            }
            Divider()
            Button("Compare Two Files…") {
                appModel.chooseTextFilePairAndCompare()
            }
            Button("Compare Two Folders…") {
                appModel.chooseFoldersAndCompare()
            }
        }
        .padding(8)
        .frame(width: 260)
    }
}
