import Foundation
import HighlightSwift
import SwiftUI

/// Provides syntax highlighting for diff text using HighlightSwift.
/// Detects language from file extensions and produces highlighted AttributedStrings.
actor SyntaxHighlighter {
    static let shared = SyntaxHighlighter()

    private let highlight = Highlight()
    private var cache: [CacheKey: AttributedString] = [:]
    private let maxCacheSize = 2000

    private struct CacheKey: Hashable {
        let text: String
        let language: HighlightLanguage
        let isDark: Bool
    }

    /// Detect language from a filename or file extension.
    static func detectLanguage(from filename: String) -> HighlightLanguage? {
        let ext = (filename as NSString).pathExtension.lowercased()
        if ext.isEmpty { return nil }
        return extensionMap[ext]
    }

    /// Highlight a single line of code, returning an AttributedString with syntax colors.
    func highlightedLine(_ text: String, language: HighlightLanguage, isDark: Bool) async -> AttributedString {
        if text.trimmingCharacters(in: .whitespaces).isEmpty {
            return AttributedString(text)
        }

        let key = CacheKey(text: text, language: language, isDark: isDark)
        if let cached = cache[key] {
            return cached
        }

        let colors: HighlightColors = isDark ? .dark(.xcode) : .light(.xcode)
        do {
            let result = try await highlight.attributedText(text, language: language, colors: colors)
            if cache.count >= maxCacheSize {
                cache.removeAll()
            }
            cache[key] = result
            return result
        } catch {
            return AttributedString(text)
        }
    }

    /// Clear the highlight cache (e.g. when switching files).
    func clearCache() {
        cache.removeAll()
    }

    // MARK: - Extension to Language mapping

    private static let extensionMap: [String: HighlightLanguage] = [
        // Swift / Apple
        "swift": .swift,
        "m": .objectiveC,
        "mm": .objectiveC,
        "h": .c,

        // C family
        "c": .c,
        "cpp": .cPlusPlus,
        "cc": .cPlusPlus,
        "cxx": .cPlusPlus,
        "hpp": .cPlusPlus,
        "cs": .cSharp,

        // JVM
        "java": .java,
        "kt": .kotlin,
        "kts": .kotlin,
        "scala": .scala,
        "gradle": .gradle,
        "groovy": .gradle,

        // Web
        "js": .javaScript,
        "jsx": .javaScript,
        "mjs": .javaScript,
        "ts": .typeScript,
        "tsx": .typeScript,
        "html": .html,
        "htm": .html,
        "css": .css,
        "scss": .scss,
        "less": .less,
        "json": .json,
        "graphql": .graphQL,
        "gql": .graphQL,

        // Scripting
        "py": .python,
        "rb": .ruby,
        "pl": .perl,
        "pm": .perl,
        "php": .php,
        "lua": .lua,
        "r": .r,
        "jl": .julia,
        "ex": .elixir,
        "exs": .elixir,
        "erl": .erlang,
        "elm": .elm,
        "clj": .clojure,
        "cljs": .clojure,
        "hs": .haskell,
        "lhs": .haskell,
        "lisp": .lisp,
        "el": .lisp,
        "scm": .lisp,

        // Systems
        "rs": .rust,
        "go": .go,
        "dart": .dart,
        "nix": .nix,
        "wasm": .webAssembly,

        // Shell / Config
        "sh": .bash,
        "bash": .bash,
        "zsh": .bash,
        "fish": .bash,
        "ps1": .shell,
        "bat": .shell,
        "cmd": .shell,

        // Data / Config
        "yaml": .yaml,
        "yml": .yaml,
        "toml": .toml,
        "xml": .html,
        "plist": .html,
        "sql": .sql,
        "proto": .protocolBuffers,
        "md": .markdown,
        "tex": .latex,

        // Other
        "dockerfile": .dockerfile,
        "mk": .makefile,
        "awk": .awk,
        "diff": .diff,
        "patch": .diff,
        "vb": .visualBasic,
        "m4": .mathematica,
        "mat": .matlab,
    ]
}
