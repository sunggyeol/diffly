import Foundation

enum AppSection: String, CaseIterable, Identifiable, Codable {
    case quickDiff
    case text
    case folders
    case json
    case history
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quickDiff: "Quick Diff"
        case .text: "Text"
        case .folders: "Folders"
        case .json: "JSON"
        case .history: "History"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .quickDiff: "bolt.horizontal.circle"
        case .text: "text.alignleft"
        case .folders: "folder"
        case .json: "curlybraces"
        case .history: "clock.arrow.circlepath"
        case .settings: "gearshape"
        }
    }
}

enum DiffViewMode: String, CaseIterable, Codable, Identifiable {
    case sideBySide
    case unified

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sideBySide: "Side by Side"
        case .unified: "Unified"
        }
    }
}

struct DiffOptions: Equatable, Codable {
    var ignoreWhitespace = false
    var ignoreLineEndings = false
    var contextLines = 3
    var viewMode: DiffViewMode = .sideBySide
}

enum DiffLineKind: String, Codable {
    case added
    case removed
    case unchanged
    case modified

    var isChanged: Bool {
        self != .unchanged
    }
}

struct CharChangeRange: Equatable, Codable {
    let start: Int
    let length: Int
}

struct DiffRow: Identifiable, Equatable, Codable {
    let id = UUID()
    let leftLineNumber: Int?
    let rightLineNumber: Int?
    let leftText: String
    let rightText: String
    let kind: DiffLineKind
    let leftHighlight: CharChangeRange?
    let rightHighlight: CharChangeRange?

    init(
        leftLineNumber: Int?,
        rightLineNumber: Int?,
        leftText: String,
        rightText: String,
        kind: DiffLineKind,
        leftHighlight: CharChangeRange? = nil,
        rightHighlight: CharChangeRange? = nil
    ) {
        self.leftLineNumber = leftLineNumber
        self.rightLineNumber = rightLineNumber
        self.leftText = leftText
        self.rightText = rightText
        self.kind = kind
        self.leftHighlight = leftHighlight
        self.rightHighlight = rightHighlight
    }
}

struct DiffHunk: Identifiable, Equatable, Codable {
    let id = UUID()
    let rows: [DiffRow]
}

struct FileMetadata: Equatable, Codable {
    let isDirectory: Bool
    let fileSize: UInt64?
    let modifiedDate: Date?
}

enum FolderDiffStatus: String, CaseIterable, Identifiable, Codable {
    case leftOnly
    case rightOnly
    case modified
    case identical
    case typeMismatch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .leftOnly: "Left Only"
        case .rightOnly: "Right Only"
        case .modified: "Modified"
        case .identical: "Identical"
        case .typeMismatch: "Type Mismatch"
        }
    }
}

enum FolderListFilter: String, CaseIterable, Identifiable, Codable {
    case all
    case changed
    case leftOnly
    case rightOnly
    case modified
    case identical
    case typeMismatch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .changed: "Changed"
        case .leftOnly: "Left Only"
        case .rightOnly: "Right Only"
        case .modified: "Modified"
        case .identical: "Identical"
        case .typeMismatch: "Type Mismatch"
        }
    }

    func includes(_ status: FolderDiffStatus) -> Bool {
        switch self {
        case .all:
            true
        case .changed:
            status != .identical
        case .leftOnly:
            status == .leftOnly
        case .rightOnly:
            status == .rightOnly
        case .modified:
            status == .modified
        case .identical:
            status == .identical
        case .typeMismatch:
            status == .typeMismatch
        }
    }
}

struct FolderEntryDiff: Identifiable, Equatable, Codable {
    let id = UUID()
    let relativePath: String
    let status: FolderDiffStatus
    let leftMetadata: FileMetadata?
    let rightMetadata: FileMetadata?
    let leftURL: URL?
    let rightURL: URL?

    var isComparableTextFile: Bool {
        guard let candidate = leftURL ?? rightURL else { return false }
        return candidate.pathExtension.lowercased() != ""
    }

    var isJSON: Bool {
        guard let candidate = leftURL ?? rightURL else { return false }
        return candidate.pathExtension.lowercased() == "json"
    }
}

enum JSONDiffKind: String, CaseIterable, Identifiable, Codable {
    case added
    case removed
    case changedType
    case changedValue
    case unchanged

    var id: String { rawValue }

    var title: String {
        switch self {
        case .added: "Added"
        case .removed: "Removed"
        case .changedType: "Type Changed"
        case .changedValue: "Value Changed"
        case .unchanged: "Unchanged"
        }
    }
}

struct JSONNodeDiff: Identifiable, Equatable, Codable {
    let id = UUID()
    let path: String
    let kind: JSONDiffKind
    let leftValue: String
    let rightValue: String
}

struct HistoryItem: Identifiable, Equatable, Codable {
    let id = UUID()
    let createdAt: Date
    let title: String
    let subtitle: String
    let section: AppSection
}

enum LaunchCommand: Equatable {
    case none
    case diff(left: URL, right: URL)
    case json(left: URL, right: URL)
    case folder(left: URL, right: URL)
    case clipboard
}
