import Foundation

actor TextDiffService {
    func diffRows(leftText: String, rightText: String, options: DiffOptions) -> [DiffRow] {
        let leftLines = splitLines(leftText)
        let rightLines = splitLines(rightText)

        let normalizedLeft = leftLines.map { normalize($0, options: options) }
        let normalizedRight = rightLines.map { normalize($0, options: options) }
        let difference = normalizedRight.difference(from: normalizedLeft)

        var removalOffsets: [Int] = []
        var insertionOffsets: [Int] = []

        for change in difference {
            switch change {
            case .remove(let offset, _, _):
                removalOffsets.append(offset)
            case .insert(let offset, _, _):
                insertionOffsets.append(offset)
            }
        }

        removalOffsets.sort()
        insertionOffsets.sort()

        var removalIndex = 0
        var insertionIndex = 0
        var leftIndex = 0
        var rightIndex = 0

        var rows: [DiffRow] = []

        func hasRemoval(at offset: Int) -> Bool {
            removalIndex < removalOffsets.count && removalOffsets[removalIndex] == offset
        }

        func hasInsertion(at offset: Int) -> Bool {
            insertionIndex < insertionOffsets.count && insertionOffsets[insertionIndex] == offset
        }

        while leftIndex < leftLines.count || rightIndex < rightLines.count {
            let removalHere = hasRemoval(at: leftIndex)
            let insertionHere = hasInsertion(at: rightIndex)

            if removalHere && insertionHere && leftIndex < leftLines.count && rightIndex < rightLines.count {
                let leftValue = leftLines[leftIndex]
                let rightValue = rightLines[rightIndex]
                let (leftHighlight, rightHighlight) = charChangeRanges(left: leftValue, right: rightValue)
                rows.append(
                    DiffRow(
                        leftLineNumber: leftIndex + 1,
                        rightLineNumber: rightIndex + 1,
                        leftText: leftValue,
                        rightText: rightValue,
                        kind: .modified,
                        leftHighlight: leftHighlight,
                        rightHighlight: rightHighlight
                    )
                )
                removalIndex += 1
                insertionIndex += 1
                leftIndex += 1
                rightIndex += 1
                continue
            }

            if removalHere && leftIndex < leftLines.count {
                rows.append(
                    DiffRow(
                        leftLineNumber: leftIndex + 1,
                        rightLineNumber: nil,
                        leftText: leftLines[leftIndex],
                        rightText: "",
                        kind: .removed,
                        leftHighlight: nil,
                        rightHighlight: nil
                    )
                )
                removalIndex += 1
                leftIndex += 1
                continue
            }

            if insertionHere && rightIndex < rightLines.count {
                rows.append(
                    DiffRow(
                        leftLineNumber: nil,
                        rightLineNumber: rightIndex + 1,
                        leftText: "",
                        rightText: rightLines[rightIndex],
                        kind: .added,
                        leftHighlight: nil,
                        rightHighlight: nil
                    )
                )
                insertionIndex += 1
                rightIndex += 1
                continue
            }

            if leftIndex < leftLines.count, rightIndex < rightLines.count {
                rows.append(
                    DiffRow(
                        leftLineNumber: leftIndex + 1,
                        rightLineNumber: rightIndex + 1,
                        leftText: leftLines[leftIndex],
                        rightText: rightLines[rightIndex],
                        kind: .unchanged,
                        leftHighlight: nil,
                        rightHighlight: nil
                    )
                )
                leftIndex += 1
                rightIndex += 1
                continue
            }

            if leftIndex < leftLines.count {
                rows.append(
                    DiffRow(
                        leftLineNumber: leftIndex + 1,
                        rightLineNumber: nil,
                        leftText: leftLines[leftIndex],
                        rightText: "",
                        kind: .removed,
                        leftHighlight: nil,
                        rightHighlight: nil
                    )
                )
                leftIndex += 1
                continue
            }

            if rightIndex < rightLines.count {
                rows.append(
                    DiffRow(
                        leftLineNumber: nil,
                        rightLineNumber: rightIndex + 1,
                        leftText: "",
                        rightText: rightLines[rightIndex],
                        kind: .added,
                        leftHighlight: nil,
                        rightHighlight: nil
                    )
                )
                rightIndex += 1
            }
        }

        return rows
    }

    func changedCount(rows: [DiffRow]) -> Int {
        rows.filter(\.kind.isChanged).count
    }

    func applyLeftToRight(row: DiffRow, leftText: String, rightText: String) -> String {
        var rightLines = splitLines(rightText)

        switch row.kind {
        case .added:
            if let rightNumber = row.rightLineNumber {
                let index = max(0, min(rightNumber - 1, rightLines.count - 1))
                if rightLines.indices.contains(index) {
                    rightLines.remove(at: index)
                }
            }
        case .removed:
            if let leftNumber = row.leftLineNumber {
                let target = max(0, min(leftNumber - 1, rightLines.count))
                rightLines.insert(row.leftText, at: target)
            }
        case .modified, .unchanged:
            if let rightNumber = row.rightLineNumber {
                let index = max(0, rightNumber - 1)
                if rightLines.indices.contains(index) {
                    rightLines[index] = row.leftText
                } else if index == rightLines.count {
                    rightLines.append(row.leftText)
                }
            }
        }

        return rightLines.joined(separator: "\n")
    }

    func applyRightToLeft(row: DiffRow, leftText: String, rightText: String) -> String {
        var leftLines = splitLines(leftText)

        switch row.kind {
        case .added:
            if let rightLine = row.rightLineNumber {
                let target = max(0, min(rightLine - 1, leftLines.count))
                leftLines.insert(row.rightText, at: target)
            }
        case .removed:
            if let leftLine = row.leftLineNumber {
                let index = max(0, min(leftLine - 1, leftLines.count - 1))
                if leftLines.indices.contains(index) {
                    leftLines.remove(at: index)
                }
            }
        case .modified, .unchanged:
            if let leftLine = row.leftLineNumber {
                let index = max(0, leftLine - 1)
                if leftLines.indices.contains(index) {
                    leftLines[index] = row.rightText
                } else if index == leftLines.count {
                    leftLines.append(row.rightText)
                }
            }
        }

        return leftLines.joined(separator: "\n")
    }

    private func splitLines(_ text: String) -> [String] {
        if text.isEmpty { return [] }
        return text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
    }

    private func normalize(_ line: String, options: DiffOptions) -> String {
        var candidate = line

        if options.ignoreLineEndings {
            candidate = candidate.replacingOccurrences(of: "\r", with: "")
        }

        if options.ignoreWhitespace {
            candidate = candidate.filter { !$0.isWhitespace }
        }

        return candidate
    }

    private func charChangeRanges(left: String, right: String) -> (CharChangeRange?, CharChangeRange?) {
        if left == right {
            return (nil, nil)
        }

        let leftChars = Array(left)
        let rightChars = Array(right)

        var prefix = 0
        while prefix < leftChars.count, prefix < rightChars.count, leftChars[prefix] == rightChars[prefix] {
            prefix += 1
        }

        var suffix = 0
        while suffix + prefix < leftChars.count,
              suffix + prefix < rightChars.count,
              leftChars[leftChars.count - 1 - suffix] == rightChars[rightChars.count - 1 - suffix] {
            suffix += 1
        }

        let leftLength = max(0, leftChars.count - prefix - suffix)
        let rightLength = max(0, rightChars.count - prefix - suffix)

        let leftRange = leftLength > 0 ? CharChangeRange(start: prefix, length: leftLength) : nil
        let rightRange = rightLength > 0 ? CharChangeRange(start: prefix, length: rightLength) : nil
        return (leftRange, rightRange)
    }
}
