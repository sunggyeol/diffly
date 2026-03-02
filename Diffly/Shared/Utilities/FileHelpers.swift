import AppKit
import Foundation

enum FileHelpers {
    static func readText(from url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    static func chooseFilePair() -> (URL, URL)? {
        let panel = NSOpenPanel()
        panel.title = "Choose Two Files"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.prompt = "Compare"

        guard panel.runModal() == .OK else { return nil }
        let urls = panel.urls
        guard urls.count == 2 else { return nil }
        return (urls[0], urls[1])
    }

    static func chooseSingleFile(title: String = "Choose File") -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Open"
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }

    static func chooseDirectory(title: String = "Choose Folder") -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Open"
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }

    static func readClipboardString() -> String? {
        NSPasteboard.general.string(forType: .string)
    }
}
