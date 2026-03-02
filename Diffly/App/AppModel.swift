import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var selectedSection: AppSection = .quickDiff
    @Published var diffOptions = DiffOptions()

    @Published var leftText = ""
    @Published var rightText = ""
    @Published var leftTextTitle = "Left"
    @Published var rightTextTitle = "Right"
    @Published var textRows: [DiffRow] = []
    @Published var textChangedLineCount = 0
    @Published var isTextDiffRunning = false

    @Published var leftFolderURL: URL?
    @Published var rightFolderURL: URL?
    @Published var folderEntries: [FolderEntryDiff] = []
    @Published var folderFilter: FolderListFilter = .changed
    @Published var isFolderDiffRunning = false

    @Published var leftJSONText = ""
    @Published var rightJSONText = ""
    @Published var jsonDiffs: [JSONNodeDiff] = []
    @Published var isJSONDiffRunning = false

    @Published var clipboardSnapshotA: String?
    @Published var clipboardSnapshotB: String?

    @Published var history: [HistoryItem] = []
    @Published var lastError: String?

    private let textService = TextDiffService()
    private let folderService = FolderDiffService()
    private let jsonService = JSONDiffService()

    private let launchCommand: LaunchCommand
    private var handledLaunchCommand = false

    var filteredFolderEntries: [FolderEntryDiff] {
        folderEntries.filter { folderFilter.includes($0.status) }
    }

    init(launchArguments: [String]) {
        self.launchCommand = LaunchArgumentParser.parse(arguments: launchArguments)
        loadPersistedOptions()
    }

    func handleLaunchCommandIfNeeded() {
        guard !handledLaunchCommand else { return }
        handledLaunchCommand = true

        switch launchCommand {
        case .none:
            break
        case .clipboard:
            compareLatestClipboard()
        case .diff(let left, let right):
            Task {
                await loadTextFiles(left: left, right: right)
            }
        case .json(let left, let right):
            Task {
                await loadJSONFiles(left: left, right: right)
            }
        case .folder(let left, let right):
            leftFolderURL = left
            rightFolderURL = right
            selectedSection = .folders
            compareFolders()
        }
    }

    func setError(_ message: String) {
        lastError = message
    }

    func clearError() {
        lastError = nil
    }

    func applyOptionChanges() {
        persistOptions()
        recomputeTextDiff()
    }

    func loadTextFiles(left: URL, right: URL) async {
        do {
            leftText = try FileHelpers.readText(from: left)
            rightText = try FileHelpers.readText(from: right)
            leftTextTitle = left.lastPathComponent
            rightTextTitle = right.lastPathComponent
            selectedSection = .text
            recomputeTextDiff()
            pushHistory(title: "Text comparison", subtitle: "\(left.lastPathComponent) vs \(right.lastPathComponent)", section: .text)
        } catch {
            setError("Could not read files: \(error.localizedDescription)")
        }
    }

    func useClipboardAsLeft() {
        guard let text = FileHelpers.readClipboardString() else {
            setError("Clipboard is empty.")
            return
        }

        clipboardSnapshotA = text
        leftText = text
        leftTextTitle = "Clipboard A"
        selectedSection = .text
        recomputeTextDiff()
    }

    func useClipboardAsRight() {
        guard let text = FileHelpers.readClipboardString() else {
            setError("Clipboard is empty.")
            return
        }

        clipboardSnapshotB = text
        rightText = text
        rightTextTitle = "Clipboard B"
        selectedSection = .text
        recomputeTextDiff()
    }

    func captureClipboardA() {
        guard let text = FileHelpers.readClipboardString() else {
            setError("Clipboard is empty.")
            return
        }

        clipboardSnapshotA = text
    }

    func captureClipboardB() {
        guard let text = FileHelpers.readClipboardString() else {
            setError("Clipboard is empty.")
            return
        }

        clipboardSnapshotB = text
    }

    func compareCapturedClipboards() {
        guard let left = clipboardSnapshotA, let right = clipboardSnapshotB else {
            setError("Capture two clipboard snapshots first.")
            return
        }

        leftText = left
        rightText = right
        leftTextTitle = "Clipboard A"
        rightTextTitle = "Clipboard B"
        selectedSection = .text
        recomputeTextDiff()
        pushHistory(title: "Clipboard comparison", subtitle: "Snapshot A vs Snapshot B", section: .text)
    }

    func compareLatestClipboard() {
        guard let right = FileHelpers.readClipboardString() else {
            setError("Clipboard is empty.")
            return
        }

        if clipboardSnapshotA == nil {
            clipboardSnapshotA = right
            setError("Captured first snapshot. Copy another value and compare again.")
            return
        }

        clipboardSnapshotB = right
        compareCapturedClipboards()
    }

    func chooseTextFilePairAndCompare() {
        guard let pair = FileHelpers.chooseFilePair() else {
            return
        }

        Task {
            await loadTextFiles(left: pair.0, right: pair.1)
        }
    }

    func recomputeTextDiff() {
        let left = leftText
        let right = rightText
        let options = diffOptions

        isTextDiffRunning = true
        clearError()

        Task {
            let rows = await textService.diffRows(leftText: left, rightText: right, options: options)
            let changed = await textService.changedCount(rows: rows)
            self.textRows = rows
            self.textChangedLineCount = changed
            self.isTextDiffRunning = false
        }
    }

    func applyLeftToRight(row: DiffRow) {
        Task {
            rightText = await textService.applyLeftToRight(row: row, leftText: leftText, rightText: rightText)
            recomputeTextDiff()
        }
    }

    func applyRightToLeft(row: DiffRow) {
        Task {
            leftText = await textService.applyRightToLeft(row: row, leftText: leftText, rightText: rightText)
            recomputeTextDiff()
        }
    }

    func chooseFoldersAndCompare() {
        guard let left = FileHelpers.chooseDirectory(title: "Choose Left Folder") else {
            return
        }

        guard let right = FileHelpers.chooseDirectory(title: "Choose Right Folder") else {
            return
        }

        leftFolderURL = left
        rightFolderURL = right
        compareFolders()
    }

    func compareFolders() {
        guard let left = leftFolderURL, let right = rightFolderURL else {
            setError("Select both folders before comparing.")
            return
        }

        isFolderDiffRunning = true
        clearError()
        selectedSection = .folders

        Task {
            do {
                let entries = try await folderService.compare(left: left, right: right)
                folderEntries = entries
                isFolderDiffRunning = false
                pushHistory(title: "Folder comparison", subtitle: "\(left.lastPathComponent) vs \(right.lastPathComponent)", section: .folders)
            } catch {
                setError("Folder comparison failed: \(error.localizedDescription)")
                isFolderDiffRunning = false
            }
        }
    }

    func openFolderEntry(_ entry: FolderEntryDiff) {
        guard let left = entry.leftURL, let right = entry.rightURL else {
            return
        }

        if entry.isJSON {
            Task {
                await loadJSONFiles(left: left, right: right)
            }
            return
        }

        Task {
            await loadTextFiles(left: left, right: right)
        }
    }

    func loadJSONFiles(left: URL, right: URL) async {
        do {
            leftJSONText = try FileHelpers.readText(from: left)
            rightJSONText = try FileHelpers.readText(from: right)
            selectedSection = .json
            compareJSON()
            pushHistory(title: "JSON comparison", subtitle: "\(left.lastPathComponent) vs \(right.lastPathComponent)", section: .json)
        } catch {
            setError("Could not read JSON files: \(error.localizedDescription)")
        }
    }

    func chooseJSONFilesAndCompare() {
        guard let pair = FileHelpers.chooseFilePair() else {
            return
        }

        Task {
            await loadJSONFiles(left: pair.0, right: pair.1)
        }
    }

    func compareJSON() {
        let left = leftJSONText
        let right = rightJSONText

        guard !left.isEmpty || !right.isEmpty else {
            jsonDiffs = []
            return
        }

        isJSONDiffRunning = true
        clearError()

        Task {
            do {
                let nodes = try await jsonService.diff(leftText: left, rightText: right)
                jsonDiffs = nodes
                isJSONDiffRunning = false
            } catch {
                setError("JSON diff failed: \(error.localizedDescription)")
                isJSONDiffRunning = false
            }
        }
    }

    func formatJSONInputs() {
        Task {
            do {
                leftJSONText = try await jsonService.formatted(text: leftJSONText)
                rightJSONText = try await jsonService.formatted(text: rightJSONText)
                compareJSON()
            } catch {
                setError("Could not format JSON: \(error.localizedDescription)")
            }
        }
    }

    private func pushHistory(title: String, subtitle: String, section: AppSection) {
        history.insert(
            HistoryItem(
                createdAt: Date(),
                title: title,
                subtitle: subtitle,
                section: section
            ),
            at: 0
        )

        if history.count > 100 {
            history = Array(history.prefix(100))
        }
    }

    private func loadPersistedOptions() {
        if let data = UserDefaults.standard.data(forKey: "diffOptions"),
           let options = try? JSONDecoder().decode(DiffOptions.self, from: data) {
            diffOptions = options
        }
    }

    private func persistOptions() {
        if let data = try? JSONEncoder().encode(diffOptions) {
            UserDefaults.standard.set(data, forKey: "diffOptions")
        }
    }
}
