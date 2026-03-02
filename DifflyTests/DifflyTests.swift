import Foundation
import XCTest
@testable import Diffly

final class DifflyTests: XCTestCase {
    func testTextDiffDetectsModifiedRows() async {
        let service = TextDiffService()
        let left = "line 1\nline 2\nline 3"
        let right = "line 1\nline two\nline 3"

        let rows = await service.diffRows(leftText: left, rightText: right, options: DiffOptions())

        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[1].kind, .modified)
        XCTAssertNotNil(rows[1].leftHighlight)
        XCTAssertNotNil(rows[1].rightHighlight)
    }

    func testTextDiffCanIgnoreWhitespace() async {
        let service = TextDiffService()
        let left = "let x = 1"
        let right = "let   x=1"

        var options = DiffOptions()
        options.ignoreWhitespace = true

        let rows = await service.diffRows(leftText: left, rightText: right, options: options)

        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .unchanged)
    }

    func testJSONDiffIgnoresObjectKeyOrder() async throws {
        let service = JSONDiffService()

        let left = """
        {
          "name": "Diffly",
          "version": 1,
          "enabled": true
        }
        """

        let right = """
        {
          "enabled": true,
          "version": 1,
          "name": "Diffly"
        }
        """

        let diffs = try await service.diff(leftText: left, rightText: right)

        XCTAssertTrue(diffs.isEmpty)
    }

    func testFolderDiffClassifiesEntries() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let left = root.appendingPathComponent("left")
        let right = root.appendingPathComponent("right")

        try FileManager.default.createDirectory(at: left, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: right, withIntermediateDirectories: true)

        try "same".write(to: left.appendingPathComponent("same.txt"), atomically: true, encoding: .utf8)
        try "same".write(to: right.appendingPathComponent("same.txt"), atomically: true, encoding: .utf8)

        try "left-only".write(to: left.appendingPathComponent("left.txt"), atomically: true, encoding: .utf8)
        try "right-only".write(to: right.appendingPathComponent("right.txt"), atomically: true, encoding: .utf8)

        try "before".write(to: left.appendingPathComponent("changed.txt"), atomically: true, encoding: .utf8)
        try "after".write(to: right.appendingPathComponent("changed.txt"), atomically: true, encoding: .utf8)

        defer {
            try? FileManager.default.removeItem(at: root)
        }

        let service = FolderDiffService()
        let entries = try await service.compare(left: left, right: right)

        let statusByPath = Dictionary(uniqueKeysWithValues: entries.map { ($0.relativePath, $0.status) })

        XCTAssertEqual(statusByPath["same.txt"], .identical)
        XCTAssertEqual(statusByPath["left.txt"], .leftOnly)
        XCTAssertEqual(statusByPath["right.txt"], .rightOnly)
        XCTAssertEqual(statusByPath["changed.txt"], .modified)
    }

    func testLaunchArgumentParserHandlesModes() {
        XCTAssertEqual(LaunchArgumentParser.parse(arguments: ["Diffly"]), .none)
        XCTAssertEqual(LaunchArgumentParser.parse(arguments: ["Diffly", "--clipboard"]), .clipboard)

        guard case .diff(let left, let right) = LaunchArgumentParser.parse(arguments: ["Diffly", "--diff", "/tmp/a", "/tmp/b"]) else {
            XCTFail("Expected diff launch command")
            return
        }

        XCTAssertEqual(left.path, "/tmp/a")
        XCTAssertEqual(right.path, "/tmp/b")
    }
}
